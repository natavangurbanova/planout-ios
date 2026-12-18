//
//  ResultViewModel.swift
//  Planout
//

import MapKit
import SwiftUI

@Observable
@MainActor
final class ResultViewModel {
    var swapping: PlanStep?
    var isAdjusting = false
    var reportingVenue: Venue?
    var placeCard: MKMapItem?
    var directionsFor: Venue?
    let calendar = CalendarExportModel()
    private(set) var shareImage: Image?
    private(set) var shareLink: URL?
    private(set) var routes: [MKPolyline] = []
    private(set) var scenes: [String: MKLookAroundScene] = [:]

    func showPlaceCard(for venue: Venue) async {
        placeCard = await PlaceCard.mapItem(for: venue)
    }

    func reportMessage(for venue: Venue) -> String {
        String(localized: "Something's wrong with this suggestion: \(venue.name)")
    }

    func renderShareImage(for plan: EveningPlan, scale: CGFloat) {
        let renderer = ImageRenderer(content: PlanShareCard(plan: plan))
        renderer.scale = scale
        renderer.proposedSize = ProposedViewSize(PlanShareCard.size)
        shareImage = renderer.cgImage.map { Image(decorative: $0, scale: scale) }
    }

    func prepareLink(for plan: EveningPlan) async {
        shareLink = nil
        shareLink = try? await PlanLinkClient().link(for: plan)
    }

    func loadStreet(for plan: EveningPlan) async {
        let venues = plan.venues
        scenes = scenes.filter { id, _ in venues.contains { $0.id == id } }
        routes = []

        var found: [MKPolyline] = []
        for (from, to) in zip(venues, venues.dropFirst()) {
            guard let route = await walk(from: from, to: to) else { break }
            found.append(route)
        }
        guard !Task.isCancelled else { return }
        if found.count == venues.count - 1 { routes = found }

        for venue in venues where scenes[venue.id] == nil {
            let scene = try? await MKLookAroundSceneRequest(coordinate: venue.coordinate).scene
            guard !Task.isCancelled else { return }
            scenes[venue.id] = scene
        }
    }

    private func walk(from: Venue, to: Venue) async -> MKPolyline? {
        let request = MKDirections.Request()
        request.source = mapItem(for: from)
        request.destination = mapItem(for: to)
        request.transportType = from.distance(to: to) <= Venue.walkableMetres ? .walking : .automobile
        return try? await MKDirections(request: request).calculate().routes.first?.polyline
    }

    private func mapItem(for venue: Venue) -> MKMapItem {
        MKMapItem(location: CLLocation(latitude: venue.latitude, longitude: venue.longitude), address: nil)
    }
}
