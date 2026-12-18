//
//  VenueScout.swift
//  Planout
//

import CoreLocation
import Foundation

nonisolated struct ScoutedVenue: Sendable, Identifiable {
    let venue: Venue
    let role: StopRole
    var score: Double

    var id: String { venue.id }
}

nonisolated struct VenueScout: Sendable {

    typealias Pool = [StopRole: [ScoutedVenue]]

    let venues: VenueServiceProtocol

    func pool(
        for slots: [BlueprintSlot],
        brief: PlanBrief,
        around coordinate: CLLocationCoordinate2D,
        radius: CLLocationDistance,
        zone: TimeZone,
        avoiding: [Venue] = []
    ) async -> Pool {
        await withTaskGroup(of: (StopRole, [ScoutedVenue]).self) { group in
            for slot in slots {
                group.addTask {
                    let found = await scout(
                        slot, brief: brief, around: coordinate, radius: radius, zone: zone, avoiding: avoiding
                    )
                    return (slot.role, found)
                }
            }
            var pool: Pool = [:]
            for await (role, found) in group { pool[role] = found }
            return pool
        }
    }

    func scout(
        _ slot: BlueprintSlot,
        brief: PlanBrief,
        around coordinate: CLLocationCoordinate2D,
        radius: CLLocationDistance,
        zone: TimeZone,
        avoiding: [Venue] = []
    ) async -> [ScoutedVenue] {
        let role = slot.role
        var ranked: [String: ScoutedVenue] = [:]

        func collect(_ terms: [String], bonus: Double) async {
            let results = await withTaskGroup(of: (Int, [Venue]).self) { group in
                for (index, term) in terms.enumerated() {
                    group.addTask {
                        let found = try? await venues.places(
                            matching: term, near: coordinate, radius: radius, limit: 25
                        )
                        return (index, found ?? [])
                    }
                }
                var collected: [Int: [Venue]] = [:]
                for await (index, found) in group { collected[index] = found }
                return terms.indices.map { collected[$0] ?? [] }
            }
            for (index, found) in results.enumerated() {
                let word = terms[index].split(separator: " ").last.map { $0.lowercased() } ?? ""
                for (position, venue) in found.enumerated() {
                    guard role.accepts(venue), venue.distance <= radius,
                          VenueQuality.isSuitable(venue, for: role, brief: brief),
                          OpeningHours.likelyOpen(venue, arrivingAt: slot.start, fallbackZone: zone)
                    else { continue }
                    let isNamedAfterSearch = venue.name.lowercased().contains(word)
                    let place = 1 - Double(position) / 30 + (index == 0 ? bonus : 0) - (isNamedAfterSearch ? 0.15 : 0)
                    if let known = ranked[venue.id] {
                        ranked[venue.id]?.score = max(known.score, place) + 0.25
                    } else {
                        let quality = VenueQuality.score(venue, for: role, brief: brief)
                        ranked[venue.id] = ScoutedVenue(venue: venue, role: role, score: place + quality)
                    }
                }
            }
        }

        let terms = StopQueries.terms(for: role, brief: brief)
        await collect(terms, bonus: terms.count > 1 ? 0.15 : 0)
        if ranked.count < 4 {
            await collect(StopQueries.fallback(for: role).filter { !terms.contains($0) }, bonus: 0)
        }

        let unique = VenueQuality.preferringLinked(VenueQuality.removingDuplicates(ranked.values.sorted {
            ($0.score, $1.venue.distance) > ($1.score, $0.venue.distance)
        }))
        let fresh = unique.filter { found in !avoiding.contains { $0.id == found.id } }
        return fresh.isEmpty ? unique : fresh
    }
}
