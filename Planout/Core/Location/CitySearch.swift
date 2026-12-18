//
//  CitySearch.swift
//  Planout
//

import Foundation
import MapKit

nonisolated struct CitySearch {

    func cities(matching query: String) async -> [PlanLocation] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return [] }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = trimmed
        request.resultTypes = .address

        guard let response = try? await MKLocalSearch(request: request).start() else { return [] }

        var seen = Set<String>()
        return response.mapItems.compactMap { item -> PlanLocation? in
            let name = item.addressRepresentations?.cityWithContext(.short)
                ?? item.name
                ?? item.address?.shortAddress
            guard let name, seen.insert(name).inserted else { return nil }

            return PlanLocation(
                name: name,
                coordinate: item.location.coordinate,
                isCurrentLocation: false
            )
        }
    }

    func areas(matching query: String, near center: CLLocationCoordinate2D?) async -> [PlanLocation] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return [] }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = trimmed
        request.resultTypes = [.address, .pointOfInterest]
        if let center {
            request.region = MKCoordinateRegion(center: center, latitudinalMeters: 60_000, longitudinalMeters: 60_000)
        }

        guard let response = try? await MKLocalSearch(request: request).start() else { return [] }

        var seen = Set<String>()
        return response.mapItems.prefix(10).compactMap { item -> PlanLocation? in
            guard let name = Self.areaName(of: item), seen.insert(name).inserted else { return nil }
            return PlanLocation(name: name, coordinate: item.location.coordinate, isCurrentLocation: false)
        }
    }

    func area(at coordinate: CLLocationCoordinate2D) async -> PlanLocation? {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        guard let request = MKReverseGeocodingRequest(location: location),
              let item = try? await request.mapItems.first,
              let name = Self.areaName(of: item)
        else { return nil }
        return PlanLocation(name: name, coordinate: coordinate, isCurrentLocation: false)
    }

    static func areaName(of item: MKMapItem) -> String? {
        let city = item.addressRepresentations?.cityName
            .flatMap { $0.split(separator: ",").last.map { $0.trimmingCharacters(in: .whitespaces) } }
        let wide = item.addressRepresentations?.cityWithContext(.short)
        guard let name = item.name, !name.isEmpty else { return wide ?? item.address?.shortAddress }
        guard let city, !name.localizedCaseInsensitiveContains(city) else {
            return name == city ? (wide ?? name) : name
        }
        return "\(name), \(city)"
    }
}
