//
//  MapKitVenueService.swift
//  Planout
//

import CoreLocation
import Foundation
import MapKit

nonisolated struct MapKitVenueService: VenueServiceProtocol {

    func venues(
        near coordinate: CLLocationCoordinate2D,
        category: VenueCategory,
        terms: [String],
        radius: CLLocationDistance,
        limit: Int
    ) async throws -> [Venue] {
        var perTerm: [[Venue]] = []
        var isOffline = false

        for term in terms {
            do {
                perTerm.append(
                    try await places(matching: term, near: coordinate, radius: radius, limit: 25)
                        .filter { $0.category == category }
                )
            } catch VenueServiceError.offline {
                isOffline = true
            }
        }

        let merged = interleave(perTerm)
        guard !merged.isEmpty else {
            throw isOffline ? VenueServiceError.offline : VenueServiceError.noResults
        }
        return Array(merged.prefix(limit))
    }

    func timeZone(at coordinate: CLLocationCoordinate2D) async -> TimeZone? {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        guard let request = MKReverseGeocodingRequest(location: location) else { return nil }
        return try? await request.mapItems.first?.timeZone
    }

    func places(
        matching query: String,
        near coordinate: CLLocationCoordinate2D,
        radius: CLLocationDistance,
        limit: Int
    ) async throws -> [Venue] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return [] }

        let span = min(radius, 40_000) * 2
        let region = MKCoordinateRegion(
            center: coordinate, latitudinalMeters: span, longitudinalMeters: span
        )

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = trimmed
        request.region = region
        request.regionPriority = .required
        request.resultTypes = .pointOfInterest

        let response: MKLocalSearch.Response
        do {
            response = try await start(request)
        } catch let error as MKError where error.code == .placemarkNotFound {
            return []
        } catch {
            throw VenueServiceError.offline
        }

        let from = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)

        return Array(
            response.mapItems
                .filter { from.distance(from: $0.location) <= span }
                .compactMap { Venue(item: $0, from: from) }
                .prefix(limit)
        )
    }

    private func start(_ request: MKLocalSearch.Request) async throws -> MKLocalSearch.Response {
        do {
            return try await MKLocalSearch(request: request).start()
        } catch let error as MKError where error.code == .loadingThrottled {
            try await Task.sleep(for: .milliseconds(900))
            return try await MKLocalSearch(request: request).start()
        }
    }

    private func interleave(_ groups: [[Venue]]) -> [Venue] {
        var seen = Set<String>()
        var result: [Venue] = []
        var index = 0

        while groups.contains(where: { index < $0.count }) {
            for group in groups where index < group.count {
                let venue = group[index]
                if seen.insert(venue.id).inserted { result.append(venue) }
            }
            index += 1
        }
        return result
    }
}

nonisolated extension Venue {
    init?(item: MKMapItem, from origin: CLLocation) {
        guard let name = item.name,
              let category = item.pointOfInterestCategory.flatMap(VenueCategory.init(pointOfInterest:))
        else { return nil }

        let place = item.location
        self.init(
            id: item.identifier?.rawValue ?? "\(name)-\(place.coordinate.latitude),\(place.coordinate.longitude)",
            name: name,
            category: category,
            latitude: place.coordinate.latitude,
            longitude: place.coordinate.longitude,
            address: item.address?.shortAddress ?? item.address?.fullAddress,
            phone: item.phoneNumber,
            url: item.url,
            distance: origin.distance(from: place),
            pointOfInterest: item.pointOfInterestCategory?.rawValue,
            timeZoneID: item.timeZone?.identifier
        )
    }
}
