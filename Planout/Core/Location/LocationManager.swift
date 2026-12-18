//
//  LocationManager.swift
//  Planout
//

import CoreLocation
import MapKit
import OSLog

@Observable
@MainActor
final class LocationManager: NSObject {

    enum Access: Equatable {
        case notDetermined, allowed, denied, restricted
    }

    private(set) var access: Access = .notDetermined
    private(set) var isLocating = false

    private let manager = CLLocationManager()
    private var continuations: [CheckedContinuation<CLLocation?, Never>] = []
    private let logger = Logger(subsystem: "com.natavangurbanova.Planout", category: "location")

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        access = Self.access(for: manager.authorizationStatus)
    }

    func requestAccess() {
        guard access == .notDetermined else { return }
        manager.requestWhenInUseAuthorization()
    }

    func currentLocation() async -> CLLocation? {
        guard access == .allowed else { return nil }
        if let recent = manager.location, recent.timestamp.timeIntervalSinceNow > -300 {
            return recent
        }

        isLocating = true
        return await withCheckedContinuation { continuation in
            continuations.append(continuation)
            manager.requestLocation()
        }
    }

    func planLocation() async -> PlanLocation? {
        if access == .notDetermined {
            requestAccess()
            for _ in 0..<40 where access == .notDetermined {
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
        guard let device = await currentLocation() else { return nil }
        let name = await placeName(for: device) ?? String(localized: "Nearby")
        return PlanLocation(name: name, coordinate: device.coordinate, isCurrentLocation: true)
    }

    func placeName(for location: CLLocation) async -> String? {
        guard let request = MKReverseGeocodingRequest(location: location),
              let item = try? await request.mapItems.first
        else { return nil }

        return item.addressRepresentations?.cityWithContext(.short)
            ?? item.address?.shortAddress
            ?? item.name
    }

    private func finish(_ location: CLLocation?) {
        isLocating = false
        let waiting = continuations
        continuations.removeAll()
        waiting.forEach { $0.resume(returning: location) }
    }

    private static func access(for status: CLAuthorizationStatus) -> Access {
        switch status {
        case .authorizedAlways, .authorizedWhenInUse: .allowed
        case .denied: .denied
        case .restricted: .restricted
        default: .notDetermined
        }
    }
}

extension LocationManager: CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        access = Self.access(for: manager.authorizationStatus)
        if access != .allowed { finish(nil) }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        finish(locations.last)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        logger.error("location failed: \(error.localizedDescription, privacy: .public)")
        finish(nil)
    }
}
