//
//  VenueQueries.swift
//  Planout
//

import Foundation
import MapKit

nonisolated enum VenueQueries {

    static func browsingTerms(for category: VenueCategory) -> [String] {
        switch category {
        case .eat: ["restaurant"]
        case .drink: ["coffee"]
        case .culture: ["cinema", "museum"]
        case .play: ["bowling"]
        case .outdoors: ["park"]
        case .nightlife: ["cocktail bar"]
        }
    }
}
