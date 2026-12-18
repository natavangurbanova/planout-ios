//
//  PlanLocation.swift
//  Planout
//

import CoreLocation
import Foundation

nonisolated struct PlanLocation: Codable, Equatable, Sendable {
    let name: String
    let latitude: Double
    let longitude: Double
    var isCurrentLocation: Bool
    var currency: String?

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var clLocation: CLLocation {
        CLLocation(latitude: latitude, longitude: longitude)
    }

    var aroundLine: String {
        isCurrentLocation
            ? String(localized: "Around you · \(name)")
            : String(localized: "Around \(name)")
    }

    init(name: String, coordinate: CLLocationCoordinate2D, isCurrentLocation: Bool) {
        self.name = name
        self.latitude = coordinate.latitude
        self.longitude = coordinate.longitude
        self.isCurrentLocation = isCurrentLocation
    }
}

@Observable
@MainActor
final class LocationStore {
    private static let defaultsKey = "planout.selectedLocation"

    private(set) var selected: PlanLocation?

    private(set) var hasLiveFix = false

    var measuresFromYou: Bool {
        selected?.isCurrentLocation == true && hasLiveFix
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.defaultsKey),
           let stored = try? JSONDecoder().decode(PlanLocation.self, from: data) {
            selected = stored
            fillCurrency(of: stored)
        }
    }

    func select(_ location: PlanLocation) {
        selected = location
        hasLiveFix = location.isCurrentLocation
        persist()
        fillCurrency(of: location)
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(selected) {
            UserDefaults.standard.set(data, forKey: Self.defaultsKey)
        }
    }

    private func fillCurrency(of location: PlanLocation) {
        guard location.currency == nil else { return }
        Task { [weak self] in
            guard let code = await AreaCurrency.code(at: location.coordinate),
                  let self, self.selected == location
            else { return }
            self.selected?.currency = code
            self.persist()
        }
    }

    func updateFromDevice(_ location: PlanLocation) {
        guard selected?.isCurrentLocation != false else { return }
        select(location)
    }

    func refreshFromDevice(using manager: LocationManager) async {
        guard selected?.isCurrentLocation != false, manager.access == .allowed,
              let device = await manager.currentLocation()
        else { return }
        let name = await manager.placeName(for: device) ?? selected?.name ?? String(localized: "Nearby")
        updateFromDevice(PlanLocation(name: name, coordinate: device.coordinate, isCurrentLocation: true))
    }
}
