//
//  EveningComposer.swift
//  Planout
//

import CoreLocation
import Foundation

nonisolated struct EveningComposer: Sendable {

    let range: PlanRange

    private static let width = 14

    var comfortableHop: CLLocationDistance {
        switch range {
        case .walk: 600
        case .ride: 900
        case .city: 1_200
        }
    }

    func compose(
        _ slots: [BlueprintSlot], from pool: VenueScout.Pool, keeping fixed: [StopRole: Venue] = [:]
    ) -> [StopRole: Venue] {
        struct Route {
            var chosen: [StopRole: Venue] = [:]
            var last: Venue?
            var score = 0.0
        }

        var routes = [Route()]
        for slot in slots {
            let options: [ScoutedVenue] = if let venue = fixed[slot.role] {
                [ScoutedVenue(venue: venue, role: slot.role, score: 1)]
            } else {
                Array((pool[slot.role] ?? []).prefix(Self.width))
            }
            guard !options.isEmpty else { continue }

            var extended: [Route] = []
            for route in routes {
                for option in options where !route.chosen.values.contains(where: { $0.id == option.id }) {
                    var next = route
                    next.chosen[slot.role] = option.venue
                    next.score += option.score - penalty(from: route.last, to: option.venue)
                    next.last = option.venue
                    extended.append(next)
                }
            }
            if !extended.isEmpty {
                routes = Array(extended.sorted { $0.score > $1.score }.prefix(120))
            }
        }
        return routes.first?.chosen ?? [:]
    }

    func reachable(_ pool: VenueScout.Pool, limit: Int) -> VenueScout.Pool {
        let roles = pool.filter { !$0.value.isEmpty }
        guard roles.count > 1 else { return pool.mapValues { Array($0.prefix(limit)) } }
        return pool.mapValues { options in
            let connected = options.sorted { connection(of: $0, in: roles) > connection(of: $1, in: roles) }
            return Array(connected.prefix(limit))
        }
    }

    private func connection(of option: ScoutedVenue, in pool: VenueScout.Pool) -> Double {
        pool.reduce(option.score) { total, entry in
            guard entry.key != option.role else { return total }
            let best = entry.value.prefix(Self.width).map { $0.score * 0.5 - penalty(from: option.venue, to: $0.venue) }.max()
            return total + (best ?? 0)
        }
    }

    func penalty(from previous: Venue?, to venue: Venue) -> Double {
        guard let previous else { return 0 }
        let hop = previous.distance(to: venue) / comfortableHop
        return hop <= 1 ? hop * 0.25 : min(0.25 + (hop - 1) * 0.45, 4)
    }
}
