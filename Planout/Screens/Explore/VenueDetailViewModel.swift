//
//  VenueDetailViewModel.swift
//  Planout
//

import Foundation
import MapKit

@Observable
@MainActor
final class VenueDetailViewModel {
    var directionsFor: Venue?
    var placeCard: MKMapItem?
    var contentHeight: CGFloat = 520

    func callURL(for venue: Venue) -> URL? {
        venue.callURL
    }

    func showPlaceCard(for venue: Venue) async {
        placeCard = await PlaceCard.mapItem(for: venue)
    }
}
