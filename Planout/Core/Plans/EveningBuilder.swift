//
//  EveningBuilder.swift
//  Planout
//

import CoreLocation
import Foundation

nonisolated struct EveningStop: Sendable {
    let role: StopRole
    var start: Date
    let venue: Venue
    var why: String?
    var estimatedCost: Double?
    var costNote: String?
    var backup: Venue?
}

nonisolated struct EveningSetting: Sendable {
    let brief: PlanBrief
    let location: PlanLocation
    let zone: TimeZone
    let calendar: Calendar
    let start: Date
    let blueprint: EveningBlueprint
    let pool: VenueScout.Pool
    let anchor: (role: StopRole, venue: Venue)?
    let avoiding: [Venue]

    var isLate: Bool { PlanGenerator.isLateNight(start, calendar: calendar) }
    var comparedCount: Int { Set(pool.values.joined().map(\.id)).count }
    var composer: EveningComposer { EveningComposer(range: brief.range) }
}

nonisolated struct EveningBuilder: Sendable {

    let venues: VenueServiceProtocol

    private static let wetChance = 0.6

    func prepare(
        brief: PlanBrief,
        location: PlanLocation,
        weather: EveningWeather?,
        anchor: Venue?,
        avoiding: [Venue],
        now: Date
    ) async throws -> EveningSetting {
        let zone = await venues.timeZone(at: location.coordinate) ?? .current
        var calendar = Calendar.current
        calendar.timeZone = zone
        var brief = brief
        brief.start = brief.start.map { EveningDay.sameClockTime($0, in: calendar) }
        brief.end = brief.end.map { EveningDay.sameClockTime($0, in: calendar) }
        brief.stopTimes = brief.stopTimes.mapValues { EveningDay.sameClockTime($0, in: calendar) }
        let start = brief.start.flatMap { $0 > now.addingTimeInterval(-15 * 60) ? $0 : nil }
            ?? PlanGenerator.firstStart(now: now, calendar: calendar)
        brief.end = brief.end.flatMap { $0 > start.addingTimeInterval(30 * 60) ? $0 : nil }
        let isTonight = start.timeIntervalSince(now) < 8 * 3_600
        let anchorRole = anchor.flatMap { StopRole(hosting: $0) }

        let blueprint = EveningBlueprint(
            brief: brief, start: start, calendar: calendar,
            isWet: isTonight && (weather?.rainChanceTonight ?? 0) >= Self.wetChance,
            including: anchorRole
        )

        var anchored: (StopRole, Venue)?
        if let anchor {
            guard let slot = blueprint.slots.first(where: { $0.role == anchorRole }) ?? blueprint.slots.first,
                  OpeningHours.likelyOpen(anchor, arrivingAt: slot.start, fallbackZone: zone)
            else { throw PlanGenerator.PlanningError.anchorClosed(name: anchor.name) }
            anchored = (slot.role, anchor)
        }

        let pool = await VenueScout(venues: venues).pool(
            for: blueprint.slots.filter { $0.role != anchored?.0 },
            brief: brief,
            around: anchor?.coordinate ?? location.coordinate,
            radius: anchor == nil ? brief.range.searchRadius : min(brief.range.searchRadius, 3_000),
            zone: zone,
            avoiding: avoiding
        )

        return EveningSetting(
            brief: brief, location: location, zone: zone, calendar: calendar, start: start,
            blueprint: blueprint, pool: pool, anchor: anchored.map { (role: $0.0, venue: $0.1) }, avoiding: avoiding
        )
    }

    func fill(_ stops: [EveningStop], in setting: EveningSetting) async -> [EveningStop] {
        var fixed = Dictionary(stops.map { ($0.role, $0.venue) }) { first, _ in first }
        if let anchor = setting.anchor { fixed[anchor.role] = anchor.venue }
        let chosen = setting.composer.compose(setting.blueprint.slots, from: setting.pool, keeping: fixed)

        var result: [EveningStop] = []
        for slot in setting.blueprint.slots {
            if let venue = chosen[slot.role] {
                let known = stops.first { $0.role == slot.role && $0.venue.id == venue.id }
                result.append(known ?? EveningStop(role: slot.role, start: slot.start, venue: venue))
            } else if let substitute = await substitute(for: slot, chosen: chosen, taken: result, in: setting) {
                result.append(substitute)
            }
        }
        return retimed(result, in: setting)
    }

    private func substitute(
        for slot: BlueprintSlot, chosen: [StopRole: Venue], taken: [EveningStop], in setting: EveningSetting
    ) async -> EveningStop? {
        let used = Array(chosen.values) + taken.map(\.venue)
        let centre = taken.last?.venue ?? chosen.values.first
        let searchRadius = setting.brief.range.searchRadius
        let radii = centre == nil ? [searchRadius] : [setting.composer.comfortableHop * 3, max(searchRadius, setting.composer.comfortableHop * 6)]
        for radius in radii {
            for role in [slot.role] + slot.role.substitutes {
                if role != slot.role, setting.blueprint.slots.contains(where: { $0.role == role }) { continue }
                let found = await VenueScout(venues: venues).scout(
                    BlueprintSlot(role: role, start: slot.start), brief: setting.brief,
                    around: centre?.coordinate ?? setting.location.coordinate, radius: radius,
                    zone: setting.zone, avoiding: setting.avoiding
                )
                if let option = found.first(where: { option in !used.contains { $0.id == option.id } }) {
                    return EveningStop(role: role, start: slot.start, venue: option.venue)
                }
            }
        }
        return nil
    }

    func retimed(_ stops: [EveningStop], in setting: EveningSetting) -> [EveningStop] {
        var timed: [EveningStop] = []
        for var stop in stops {
            if let last = timed.last {
                let metres = last.venue.distance(to: stop.venue)
                let travel = metres <= Venue.walkableMetres ? Venue.walkingMinutes(for: metres) : 20
                let ready = last.start.addingTimeInterval(Double(last.role.minutes + travel) * 60)
                stop.start = max(stop.start, Self.rounded(ready))
            } else {
                stop.start = setting.start
            }
            timed.append(stop)
        }
        return timed
    }

    private static func rounded(_ date: Date) -> Date {
        let step: TimeInterval = 5 * 60
        return Date(timeIntervalSinceReferenceDate: (date.timeIntervalSinceReferenceDate / step).rounded(.up) * step)
    }

    func plan(
        _ stops: [EveningStop], in setting: EveningSetting, title: String, summary: String? = nil,
        totalEstimate: Double? = nil, currency: String? = nil, fitsBudget: Bool? = nil
    ) -> EveningPlan {
        let brief = setting.brief
        let steps = stops.enumerated().map { index, stop in
            let venue = stop.venue.measured(from: setting.location.coordinate)
            return PlanStep(
                id: venue.id,
                kind: PlanGenerator.kind(at: index, of: stops.count, category: venue.category),
                title: venue.name,
                detail: venue.address,
                hopDetail: PlanGenerator.hop(to: stop.venue, from: index > 0 ? stops[index - 1].venue : nil),
                suggestion: String(localized: stop.role.reason(company: brief.company, mood: brief.mood)),
                venue: venue,
                suggestedTime: stop.start,
                activity: stop.role.activity,
                timeZoneID: setting.zone.identifier,
                why: stop.why,
                estimatedCost: stop.estimatedCost,
                costNote: stop.costNote,
                role: stop.role,
                backup: chosenBackup(for: stop, among: stops) ?? backup(for: stop, among: stops, in: setting)
            )
        }
        return EveningPlan(
            id: UUID(), title: title, company: brief.company, mood: brief.mood, budget: brief.budget,
            range: brief.range, locationName: setting.location.name, steps: steps,
            summary: summary, totalEstimate: totalEstimate, currency: currency ?? brief.currency, fitsBudget: fitsBudget,
            budgetLimit: brief.exact.map { Double($0.perPerson ? $0.amount * brief.people : $0.amount) },
            people: brief.people, comparedCount: setting.comparedCount
        )
    }

    private func chosenBackup(for stop: EveningStop, among stops: [EveningStop]) -> Venue? {
        guard let backup = stop.backup, !stops.contains(where: { $0.venue.id == backup.id }) else { return nil }
        return backup
    }

    private func backup(for stop: EveningStop, among stops: [EveningStop], in setting: EveningSetting) -> Venue? {
        guard !stop.role.isFree else { return nil }
        let nearby = (setting.pool[stop.role] ?? []).filter { option in
            !stops.contains { $0.venue.id == option.id }
                && stop.venue.distance(to: option.venue) <= setting.composer.comfortableHop
        }
        return nearby.max {
            $0.score - setting.composer.penalty(from: stop.venue, to: $0.venue)
                < $1.score - setting.composer.penalty(from: stop.venue, to: $1.venue)
        }?.venue
    }
}
