//
//  OpeningHours.swift
//  Planout
//

import Foundation
import MapKit

nonisolated enum OpeningHours {

    struct Window: Sendable {
        let opens: Int
        let lastArrival: Int

        func contains(_ minute: Int) -> Bool {
            opens <= lastArrival
                ? (opens...lastArrival).contains(minute)
                : minute >= opens || minute <= lastArrival
        }
    }

    static func window(for venue: Venue) -> Window {
        if let raw = venue.pointOfInterest,
           let window = window(for: MKPointOfInterestCategory(rawValue: raw)) {
            return window
        }
        return window(for: venue.category)
    }

    static func likelyOpen(_ venue: Venue, arrivingAt date: Date, fallbackZone: TimeZone) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = venue.timeZoneID.flatMap(TimeZone.init(identifier:)) ?? fallbackZone
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return window(for: venue).contains((parts.hour ?? 0) * 60 + (parts.minute ?? 0))
    }

    private static func at(_ hour: Int, _ minute: Int = 0) -> Int { hour * 60 + minute }

    private static func window(for poi: MKPointOfInterestCategory) -> Window? {
        switch poi {
        case .museum: Window(opens: at(10), lastArrival: at(16, 30))
        case .movieTheater: Window(opens: at(11), lastArrival: at(23, 30))
        case .theater: Window(opens: at(17, 30), lastArrival: at(20, 30))
        case .restaurant: Window(opens: at(11, 30), lastArrival: at(23, 30))
        case .bakery: Window(opens: at(7), lastArrival: at(17))
        case .foodMarket: Window(opens: at(8), lastArrival: at(18))
        case .cafe: Window(opens: at(7, 30), lastArrival: at(22, 30))
        case .brewery: Window(opens: at(12), lastArrival: at(1))
        case .winery: Window(opens: at(11), lastArrival: at(17))
        case .park: Window(opens: at(6), lastArrival: at(21, 30))
        case .landmark, .nationalMonument: Window(opens: at(7), lastArrival: at(23, 30))
        case .castle, .fortress: Window(opens: at(9), lastArrival: at(21))
        case .planetarium: Window(opens: at(10), lastArrival: at(19))
        case .bowling: Window(opens: at(11), lastArrival: at(22, 30))
        case .miniGolf, .goKart, .skating, .rockClimbing: Window(opens: at(10), lastArrival: at(21))
        case .amusementPark, .fairground: Window(opens: at(11), lastArrival: at(20, 30))
        case .aquarium: Window(opens: at(10), lastArrival: at(18))
        case .zoo: Window(opens: at(9), lastArrival: at(16, 30))
        case .beach: Window(opens: at(7), lastArrival: at(20))
        case .nationalPark: Window(opens: at(7), lastArrival: at(17, 30))
        case .marina: Window(opens: at(7), lastArrival: at(23))
        case .nightlife: Window(opens: at(18), lastArrival: at(3))
        case .musicVenue: Window(opens: at(18), lastArrival: at(1))
        default: nil
        }
    }

    private static func window(for category: VenueCategory) -> Window {
        switch category {
        case .eat: Window(opens: at(11, 30), lastArrival: at(23, 30))
        case .drink: Window(opens: at(7, 30), lastArrival: at(23))
        case .culture: Window(opens: at(10), lastArrival: at(18))
        case .play: Window(opens: at(11), lastArrival: at(21))
        case .outdoors: Window(opens: at(6), lastArrival: at(21, 30))
        case .nightlife: Window(opens: at(18), lastArrival: at(3))
        }
    }
}
