//
//  AIPlanner.swift
//  Planout
//

import CoreLocation
import Foundation

nonisolated struct AIPlanner {

    let venues: VenueServiceProtocol
    var client = PlannerClient()

    private static let optionBudget = 28
    private static let minOptions = 6

    func plan(
        brief: PlanBrief,
        location: PlanLocation,
        weather: EveningWeather?,
        userID: String,
        anchor: Venue?,
        avoiding: [Venue],
        now: Date = .now
    ) async throws -> EveningPlan? {
        let builder = EveningBuilder(venues: venues)
        let setting = try await builder.prepare(
            brief: brief, location: location, weather: weather, anchor: anchor, avoiding: avoiding, now: now
        )
        let menu = options(in: setting)
        guard !menu.isEmpty else { return nil }

        var byID: [String: ScoutedVenue] = [:]
        var slots: [PlannerSlot] = []
        for slot in setting.blueprint.slots {
            let listed = (menu[slot.role] ?? []).map { option in
                let id = String(byID.count + 1)
                byID[id] = option
                return "\(id) \(option.venue.name) · \(Self.type(of: option.venue)) · \(Self.metres(option.venue.distance))"
            }
            guard !listed.isEmpty else { continue }
            slots.append(PlannerSlot(slot: slot.role.rawValue, time: Self.format(slot.start, "HH:mm", setting.zone), options: listed))
        }

        let request = PlannerRequest(
            userID: userID,
            locale: Bundle.main.preferredLocalizations.first ?? "en",
            brief: describe(setting),
            when: Self.format(setting.start, "EEE d MMM", setting.zone),
            weather: start(setting.start, isNear: now) ? weather.map(Self.describe) : nil,
            stops: slots
        )

        let response = try await client.plan(request)
        var shortlist: VenueScout.Pool = [:]
        var notes: [String: PlannerStop] = [:]
        for stop in response.plan.stops {
            guard let option = byID[stop.id], notes[option.id] == nil else { continue }
            let ranked = shortlist[option.role, default: []]
            guard ranked.count < 2 else { continue }
            shortlist[option.role] = ranked + [ScoutedVenue(venue: option.venue, role: option.role, score: ranked.isEmpty ? 1 : 0.8)]
            notes[option.id] = stop
        }
        var fixed: [StopRole: Venue] = [:]
        if let anchor = setting.anchor { fixed[anchor.role] = anchor.venue }
        let route = setting.composer.compose(setting.blueprint.slots, from: shortlist, keeping: fixed)
        let picked = setting.blueprint.slots.compactMap { slot -> EveningStop? in
            guard let venue = route[slot.role], let note = notes[venue.id] else { return nil }
            let backup = shortlist[slot.role]?.first {
                $0.id != venue.id && venue.distance(to: $0.venue) <= setting.composer.comfortableHop * 1.5
            }
            return EveningStop(
                role: slot.role, start: slot.start, venue: venue,
                why: note.why, estimatedCost: note.cost, backup: backup?.venue
            )
        }
        guard !picked.isEmpty else { return nil }

        let stops = await builder.fill(withoutDetours(picked, in: setting), in: setting)
        let isUnchanged = stops.map(\.venue.id) == picked.map(\.venue.id)
        let costs = stops.map { $0.estimatedCost ?? ($0.role.isFree ? 0 : nil) }
        let total = costs.contains(nil) ? nil : costs.compactMap(\.self).reduce(0, +)
        return builder.plan(
            stops, in: setting,
            title: isUnchanged ? response.plan.title : PlanGenerator.title(for: stops),
            summary: isUnchanged ? response.plan.summary : nil,
            totalEstimate: total,
            currency: brief.exact?.currencyCode ?? brief.currency,
            fitsBudget: total == nil ? nil : response.plan.fits
        )
    }

    private func start(_ start: Date, isNear now: Date) -> Bool {
        start.timeIntervalSince(now) <= 8 * 3_600
    }

    private func withoutDetours(_ picked: [EveningStop], in setting: EveningSetting) -> [EveningStop] {
        let limit = setting.composer.comfortableHop * 3
        return picked.reduce(into: []) { kept, stop in
            if let last = kept.last, last.venue.distance(to: stop.venue) > limit { return }
            kept.append(stop)
        }
    }

    private func options(in setting: EveningSetting) -> [StopRole: [ScoutedVenue]] {
        let slots = setting.blueprint.slots
        guard !slots.isEmpty else { return [:] }
        let limit = max(Self.minOptions, Self.optionBudget / slots.count)
        let pool = setting.composer.reachable(setting.pool, limit: limit)
        var seen = Set<String>()
        var menu: [StopRole: [ScoutedVenue]] = [:]
        for slot in slots {
            let options = if let anchor = setting.anchor, anchor.role == slot.role {
                [ScoutedVenue(venue: anchor.venue, role: anchor.role, score: 1)]
            } else {
                pool[slot.role] ?? []
            }
            let fresh = options.filter { seen.insert($0.id).inserted }
            if !fresh.isEmpty { menu[slot.role] = fresh }
        }
        return menu
    }

    private func describe(_ setting: EveningSetting) -> String {
        let brief = setting.brief
        var parts = [
            "\(brief.company.rawValue), \(brief.people) people",
            "mood \(brief.mood.rawValue)",
            "range \(brief.range.rawValue)",
        ]
        if !brief.kinds.isEmpty { parts.append("wants \(brief.kinds.map(\.rawValue).joined(separator: ", "))") }
        if !brief.vibes.isEmpty { parts.append("vibes \(brief.vibes.map(\.rawValue).joined(separator: ", "))") }
        if let exact = brief.exact {
            parts.append("budget \(exact.amount) \(exact.currencyCode) \(exact.perPerson ? "per person" : "total")")
        } else {
            parts.append("spend \(brief.spend?.rawValue ?? brief.budget.rawValue) in \(brief.currency)")
        }
        if let end = brief.end { parts.append("end by \(Self.format(end, "HH:mm", setting.zone))") }
        if let anchor = setting.anchor { parts.append("fixed stop \(anchor.venue.name)") }
        let words = [brief.ownWords, brief.note].map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        if !words.isEmpty { parts.append("their words: \(words.joined(separator: " / ").prefix(300))") }
        return parts.joined(separator: "; ")
    }

    private static func describe(_ weather: EveningWeather) -> String {
        let celsius = Int(weather.temperature.converted(to: .celsius).value.rounded())
        return "\(weather.condition), \(celsius)°C, rain \(Int((weather.rainChanceTonight * 100).rounded()))%"
    }

    private static func metres(_ distance: Double) -> String {
        "\(Int((distance / 50).rounded()) * 50)m"
    }

    private static func type(of venue: Venue) -> String {
        venue.pointOfInterest?.replacingOccurrences(of: "MKPOICategory", with: "") ?? venue.category.rawValue
    }

    private static func format(_ date: Date, _ pattern: String, _ zone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = zone
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }
}
