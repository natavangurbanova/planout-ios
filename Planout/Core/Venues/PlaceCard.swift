//
//  PlaceCard.swift
//  Planout
//

import MapKit

nonisolated enum PlaceCard {

    static func isAvailable(for venue: Venue) -> Bool {
        !venue.id.contains(",")
    }

    @MainActor
    static func mapItem(for venue: Venue) async -> MKMapItem? {
        guard isAvailable(for: venue), let identifier = MKMapItem.Identifier(rawValue: venue.id) else { return nil }
        return try? await MKMapItemRequest(mapItemIdentifier: identifier).mapItem
    }
}
