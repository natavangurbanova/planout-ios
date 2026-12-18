//
//  MockVenueService.swift
//  Planout
//

import CoreLocation
import Foundation

nonisolated struct MockVenueService: VenueServiceProtocol {
    var delay: Duration = .milliseconds(350)

    func venues(
        near coordinate: CLLocationCoordinate2D,
        category: VenueCategory,
        terms: [String],
        radius: CLLocationDistance,
        limit: Int
    ) async throws -> [Venue] {
        try await Task.sleep(for: delay)

        return (0..<min(limit, 6)).map { index in
            Venue(
                id: "\(category.rawValue)-\(index)",
                name: Self.names[category]?[index % 3] ?? "Nearby spot",
                category: category,
                latitude: coordinate.latitude + Double(index) * 0.001,
                longitude: coordinate.longitude + Double(index) * 0.001,
                address: "Sample street \(index + 1)",
                phone: nil,
                url: nil,
                distance: Double(220 + index * 180)
            )
        }
    }

    private static let names: [VenueCategory: [String]] = [
        .eat: ["Fontana", "Qala Yard", "Terrace No. 7"],
        .drink: ["Sahil Coffee", "Old Town Roasters", "Balcony Bar"],
        .culture: ["Park Cinema", "City Museum", "Opera House"],
        .outdoors: ["Seaside Boulevard", "Upland Park", "Fountain Square"],
        .nightlife: ["Jazz at Sahil", "Night Market", "Rooftop Sessions"],
    ]

    func timeZone(at coordinate: CLLocationCoordinate2D) async -> TimeZone? { nil }

    func places(
        matching query: String,
        near coordinate: CLLocationCoordinate2D,
        radius: CLLocationDistance,
        limit: Int
    ) async throws -> [Venue] {
        try await venues(near: coordinate, category: .eat, terms: [query], radius: radius, limit: limit)
    }
}
