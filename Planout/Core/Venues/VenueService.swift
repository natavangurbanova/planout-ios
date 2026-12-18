//
//  VenueService.swift
//  Planout
//

import CoreLocation
import Foundation
import MapKit
import SwiftUI

nonisolated enum VenueCategory: String, CaseIterable, Identifiable, Sendable, Codable {
    case eat, drink, culture, play, outdoors, nightlife

    var id: String { rawValue }

    var label: LocalizedStringResource {
        switch self {
        case .eat: "Eat"
        case .drink: "Coffee & drinks"
        case .culture: "Culture"
        case .play: "Things to do"
        case .outdoors: "Outdoors"
        case .nightlife: "Nightlife"
        }
    }

    var icon: Icon {
        switch self {
        case .eat: Icons.dine
        case .drink: Icons.cup
        case .culture: Icons.film
        case .play: Icons.bolt
        case .outdoors: Icons.leaf
        case .nightlife: Icons.music
        }
    }

    var isIndoors: Bool { self != .outdoors }

    init?(pointOfInterest: MKPointOfInterestCategory) {
        if let match = Self.allCases.first(where: { $0.pointsOfInterest.contains(pointOfInterest) }) {
            self = match
        } else {
            return nil
        }
    }

    var pointsOfInterest: [MKPointOfInterestCategory] {
        switch self {
        case .eat: [.restaurant, .bakery, .foodMarket]
        case .drink: [.cafe, .brewery, .winery, .distillery]
        case .culture: [.movieTheater, .museum, .theater, .planetarium]
        case .play: [.bowling, .miniGolf, .amusementPark, .aquarium, .zoo, .goKart, .skating, .rockClimbing, .fairground]
        case .outdoors: [.park, .beach, .nationalPark, .marina, .landmark, .castle, .fortress, .nationalMonument]
        case .nightlife: [.nightlife, .musicVenue]
        }
    }
}

extension VenueCategory {
    var tint: Color {
        switch self {
        case .eat: Theme.Palette.accentBright
        case .drink: Theme.Palette.lilac
        case .culture: Theme.Palette.sky
        case .play: Theme.Palette.accent
        case .outdoors: Theme.Palette.sage
        case .nightlife: Theme.Palette.blush
        }
    }

    var gradient: LinearGradient {
        let pair: (Color, Color) = switch self {
        case .eat: (Theme.Palette.clay, Theme.Palette.wine)
        case .drink: (Theme.Palette.plumDeep, Theme.Palette.plumNight)
        case .culture: (Theme.Palette.steel, Theme.Palette.navyDeep)
        case .play: (Theme.Palette.clay, Theme.Palette.plumDeep)
        case .outdoors: (Theme.Palette.forest, Theme.Palette.forestDeep)
        case .nightlife: (Theme.Palette.rose, Theme.Palette.aubergine)
        }
        return Theme.Grad.board(pair.0, pair.1)
    }
}

nonisolated extension VenueCategory {
    func suggestion(mood: MoodType) -> LocalizedStringResource {
        switch self {
        case .eat:
            mood == .celebratory
                ? "Make it the centre of the evening — order properly, take your time, no rushing to the next thing."
                : "Sit down and eat properly. Arriving a little early usually means no wait."
        case .drink:
            mood == .tired
                ? "Somewhere to sit quietly with something warm. One drink, then home is a fine evening."
                : "Good for talking without shouting. One or two — the point is the conversation."
        case .culture:
            "Give it an hour. Check what's showing before you set off, and go in without a plan to finish anything."
        case .play:
            "An hour of this and nobody is thinking about work. Book ahead if it's a weekend."
        case .outdoors:
            "Walk it slowly, end to end, with no destination. This is the part of the evening you'll remember."
        case .nightlife:
            "This is the late half of the night. It fills up after ten, so go when you're ready to stay a while."
        }
    }
}

nonisolated struct Venue: Identifiable, Equatable, Sendable, Codable {
    let id: String
    let name: String
    let category: VenueCategory
    let latitude: Double
    let longitude: Double
    let address: String?
    let phone: String?
    let url: URL?
    let distance: CLLocationDistance
    var pointOfInterest: String? = nil
    var timeZoneID: String? = nil

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    func measured(from coordinate: CLLocationCoordinate2D) -> Venue {
        let origin = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let here = CLLocation(latitude: latitude, longitude: longitude)
        return Venue(
            id: id, name: name, category: category,
            latitude: latitude, longitude: longitude,
            address: address, phone: phone, url: url,
            distance: origin.distance(from: here),
            pointOfInterest: pointOfInterest, timeZoneID: timeZoneID
        )
    }

    var distanceText: String {
        Measurement(value: distance, unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .road))
    }

    func summary(showingDistance: Bool) -> String {
        let label = String(localized: category.label)
        return showingDistance ? "\(label) · \(distanceText)" : label
    }
}

protocol VenueServiceProtocol: Sendable {
    func venues(
        near coordinate: CLLocationCoordinate2D,
        category: VenueCategory,
        terms: [String],
        radius: CLLocationDistance,
        limit: Int
    ) async throws -> [Venue]

    func timeZone(at coordinate: CLLocationCoordinate2D) async -> TimeZone?

    func places(
        matching query: String,
        near coordinate: CLLocationCoordinate2D,
        radius: CLLocationDistance,
        limit: Int
    ) async throws -> [Venue]
}

extension VenueServiceProtocol {
    func venues(
        near coordinate: CLLocationCoordinate2D,
        category: VenueCategory,
        radius: CLLocationDistance,
        limit: Int
    ) async throws -> [Venue] {
        try await venues(
            near: coordinate,
            category: category,
            terms: VenueQueries.browsingTerms(for: category),
            radius: radius,
            limit: limit
        )
    }
}

nonisolated enum VenueServiceError: LocalizedError {
    case offline
    case noResults

    var errorDescription: String? {
        switch self {
        case .offline:
            String(localized: "We couldn't reach the map. Check your connection and try again.")
        case .noResults:
            String(localized: "Nothing nearby in this category.")
        }
    }
}
