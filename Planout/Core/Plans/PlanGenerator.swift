//
//  PlanGenerator.swift
//  Planout
//

import CoreLocation
import Foundation

nonisolated struct PlanGenerator {

    let venues: VenueServiceProtocol

    enum PlanningError: Error, Equatable {
        case closedAtThisHour
        case anchorClosed(name: String)
    }

    func plan(
        brief: PlanBrief,
        location: PlanLocation,
        weather: EveningWeather? = nil,
        anchor: Venue? = nil,
        avoiding: [Venue] = [],
        now: Date = .now
    ) async throws -> EveningPlan? {
        let builder = EveningBuilder(venues: venues)
        let setting = try await builder.prepare(
            brief: brief, location: location, weather: weather, anchor: anchor, avoiding: avoiding, now: now
        )
        let stops = await builder.fill([], in: setting)
        guard !stops.isEmpty else {
            if setting.isLate { throw PlanningError.closedAtThisHour }
            return nil
        }
        return builder.plan(stops, in: setting, title: Self.title(for: stops))
    }

    func alternatives(
        to step: PlanStep,
        venue: Venue,
        near coordinate: CLLocationCoordinate2D,
        brief: PlanBrief,
        excluding taken: [Venue]
    ) async -> [Venue] {
        let role = step.role ?? StopRole(hosting: venue) ?? .dinner
        let scout = VenueScout(venues: venues)
        let reach = EveningComposer(range: brief.range).comfortableHop * 2
        var found: [Venue] = []
        for (index, role) in ([role] + role.substitutes.prefix(1)).enumerated() {
            let options = await scout.scout(
                BlueprintSlot(role: role, start: step.suggestedTime), brief: brief,
                around: coordinate, radius: reach, zone: step.timeZone
            )
            let usable = options.map(\.venue).filter { option in
                !taken.contains { $0.id == option.id } && !found.contains { $0.id == option.id }
            }
            found += usable.prefix(index == 0 ? 6 : 2)
            if found.count >= 4 { break }
        }
        return found
    }

    static func hop(to venue: Venue, from previous: Venue?) -> String? {
        guard let previous else { return nil }
        let metres = CLLocation(latitude: previous.latitude, longitude: previous.longitude)
            .distance(from: CLLocation(latitude: venue.latitude, longitude: venue.longitude))
        return String(localized: "\(EveningPlan.format(metres)) from \(previous.name)")
    }

    static func kind(at index: Int, of count: Int, category: VenueCategory) -> PlanStepKind {
        if index == 0, category == .eat { return .eat }
        if index == count - 1, count > 1 { return .windDown }
        return .then
    }

    static func title(for stops: [EveningStop]) -> String {
        guard stops.count == 1, let stop = stops.first else { return title(for: stops.map(\.role)) }
        return String(localized: "\(title(for: [stop.role])) at \(stop.venue.name)")
    }

    static func title(for roles: [StopRole]) -> String {
        let parts = roles.enumerated().map { index, role in
            let phrase = String(localized: role.phrase)
            return index == 0 ? phrase.prefix(1).uppercased() + phrase.dropFirst() : phrase
        }
        switch parts.count {
        case 0: return String(localized: "An evening out")
        case 1: return parts[0]
        default:
            let opening = parts.dropLast().joined(separator: ", ")
            return String(localized: "\(opening), then \(parts[parts.count - 1])")
        }
    }

    static let stepGap: TimeInterval = 90 * 60

    static func isLateNight(_ date: Date, calendar: Calendar) -> Bool {
        let hour = calendar.component(.hour, from: date)
        return hour >= 22 || hour < 5
    }

    private func startTimes(count: Int, now: Date, calendar: Calendar = .current) -> [Date] {
        let start = Self.firstStart(now: now, calendar: calendar)
        return (0..<count).map { start.addingTimeInterval(Double($0) * Self.stepGap) }
    }

    static func firstStart(now: Date, calendar: Calendar) -> Date {
        let day = EveningDay.start(of: now, calendar: calendar)
        let evening = calendar.date(bySettingHour: 19, minute: 0, second: 0, of: day) ?? now
        let soon = now.addingTimeInterval(30 * 60)
        let raw = max(evening, soon)

        let minute = calendar.component(.minute, from: raw)
        let rounded = calendar.date(
            bySetting: .minute, value: ((minute + 14) / 15 * 15) % 60, of: raw
        ) ?? raw
        return rounded < raw ? rounded.addingTimeInterval(3_600) : rounded
    }

    func stayInPlan(
        company: CompanyType, mood: MoodType, budget: BudgetType,
        location: PlanLocation, now: Date = .now
    ) -> EveningPlan {
        let times = startTimes(count: 3, now: now)
        let steps = Self.homeSteps(for: company, mood: mood)

        return EveningPlan(
            id: UUID(),
            title: Self.homeTitle(for: company),
            company: company,
            mood: mood,
            budget: budget,
            locationName: location.name,
            steps: zip(steps, times).map { step, time in
                PlanStep(
                    id: step.id, kind: step.kind, title: step.title,
                    detail: step.detail, hopDetail: nil, suggestion: nil, venue: nil,
                    suggestedTime: time, activity: .nightIn
                )
            }
        )
    }

    private static func homeTitle(for company: CompanyType) -> String {
        switch company {
        case .family: String(localized: "A proper evening in, together")
        case .partner: String(localized: "A slow night in, just you two")
        case .friends: String(localized: "A night in with friends")
        case .solo: String(localized: "A slow night in")
        }
    }

    private static func homeSteps(
        for company: CompanyType, mood: MoodType
    ) -> [(id: String, kind: PlanStepKind, title: String, detail: String?)] {
        switch company {
        case .family:
            [
                ("in-eat", .eat,
                 String(localized: "Cook one thing together"),
                 String(localized: "Pick something everyone can help with — pasta, pizza, tacos. About 40 minutes, no shopping trip.")),
                ("in-do", .then,
                 String(localized: "A game or one film — decided before you sit down"),
                 String(localized: "Let the youngest choose the game, or the oldest choose the film. Agreeing first is what stops the scrolling.")),
                ("in-wind", .windDown,
                 String(localized: "Tea, and everyone says one good thing about today"),
                 String(localized: "Phones face-down on the table for the last twenty minutes.")),
            ]
        case .partner:
            [
                ("in-eat", .eat,
                 String(localized: "Cook together, phones in another room"),
                 String(localized: "Something you already have in. One of you cooks, the other pours the drinks.")),
                ("in-do", .then,
                 String(localized: "One film, chosen in under five minutes"),
                 String(localized: "Set a timer for picking. Whoever chose last time doesn't choose tonight.")),
                ("in-wind", .windDown,
                 String(localized: "Lights down, music on, talk for twenty minutes"),
                 String(localized: "No screens. It's the part of the evening you'll actually remember.")),
            ]
        case .friends:
            [
                ("in-eat", .eat,
                 String(localized: "Order in, or cook one big shared thing"),
                 String(localized: "Whatever needs the least effort — the point is the table, not the food.")),
                ("in-do", .then,
                 String(localized: "A game everyone knows the rules to"),
                 String(localized: "Cards, a quiz, anything that keeps people talking instead of watching.")),
                ("in-wind", .windDown,
                 String(localized: "Last round, then call it"),
                 String(localized: "Ending while it's still good is the trick.")),
            ]
        case .solo:
            [
                ("in-eat", .eat,
                 String(localized: "Cook one proper meal for yourself"),
                 String(localized: "Not standing at the counter — a plate, a table, twenty minutes.")),
                ("in-do", .then,
                 mood == .tired
                    ? String(localized: "A long bath or one episode — nothing that needs deciding")
                    : String(localized: "The thing you keep meaning to do — a book, a project, a run"),
                 String(localized: "Pick it now, before the evening picks for you.")),
                ("in-wind", .windDown,
                 String(localized: "Phone charging in another room, lights low, in bed by eleven"),
                 String(localized: "That's the whole plan. It works.")),
            ]
        }
    }
}
