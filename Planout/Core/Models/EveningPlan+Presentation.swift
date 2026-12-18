//
//  EveningPlan+Presentation.swift
//  Planout
//

import CoreLocation
import Foundation

extension EveningPlan {
    var day: Date {
        steps.first?.suggestedTime ?? createdAt
    }

    var calendar: Calendar {
        var calendar = Calendar.current
        if let step = steps.first { calendar.timeZone = step.timeZone }
        return calendar
    }

    var dayLabel: String { EveningDay.label(for: day, calendar: calendar) }

    var kicker: LocalizedStringResource {
        let label = dayLabel
        switch company {
        case .solo: return "\(label) · just you"
        case .partner: return "\(label) · for two"
        case .friends, .family: return "\(label) · for \(people ?? 4)"
        }
    }

    var timeWindow: String? {
        guard let first = steps.first else { return nil }
        guard let last = steps.last, steps.count > 1 else { return first.timeText }
        return "\(first.timeText) – \(last.endTimeText)"
    }

    var walkingText: String? {
        guard walkingMetres > 0 else { return nil }
        return range == .walk || hops.allSatisfy({ $0 <= 1_200 })
            ? String(localized: "\(EveningPlan.format(walkingMetres)) on foot")
            : String(localized: "\(EveningPlan.format(walkingMetres)) between stops")
    }

    func pinShift(at index: Int) -> (x: Double, y: Double) {
        let stops = venues
        guard stops.indices.contains(index) else { return (0, 0) }
        let span = stops.flatMap { a in stops.map { a.distance(to: $0) } }.max() ?? 0
        let close = max(60, span * 0.16)
        guard let neighbour = stops[..<index].first(where: { $0.distance(to: stops[index]) < close }) else { return (0, 0) }
        let dx = stops[index].longitude - neighbour.longitude
        let dy = neighbour.latitude - stops[index].latitude
        let length = (dx * dx + dy * dy).squareRoot()
        guard length > 0 else { return (30, 0) }
        return (dx / length * 30, dy / length * 30)
    }

    func hasEnded(at now: Date = .now) -> Bool {
        guard let last = steps.last else { return false }
        return last.suggestedTime.addingTimeInterval(last.duration) < now
    }

    var isTonight: Bool {
        EveningDay.offset(of: day, calendar: calendar) <= 0
    }

    var keptLabel: LocalizedStringResource {
        isTonight ? "Kept for tonight ✓" : "Plan kept ✓"
    }

    var stopsText: String {
        steps.count == 1 ? String(localized: "1 stop") : String(localized: "\(steps.count) stops")
    }

    var costs: [(label: String, amount: Double)] {
        steps.compactMap { step in
            step.estimatedCost.map { (String(localized: step.activity.shortLabel), $0) }
        }
    }

    var shareText: String {
        let lines = steps.map { step in
            let place = [step.title, step.venue?.address].compactMap { $0 }.joined(separator: " — ")
            return "\(step.timeText)  \(place)"
        }
        return ([title, summary ?? meta, ""] + lines).joined(separator: "\n")
    }

    func number(of step: PlanStep) -> Int {
        (steps.firstIndex { $0.id == step.id } ?? 0) + 1
    }

    var reassurances: [String] {
        guard !venues.isEmpty else { return [] }
        var lines: [String] = []
        if let comparedCount, comparedCount > 5 {
            lines.append(String(localized: "Picked from \(comparedCount) places around \(locationName)"))
        }
        if let longest = hops.max(), longest <= Venue.walkableMetres {
            lines.append(String(localized: "Never more than a \(Venue.walkingMinutes(for: longest)) minute walk between stops"))
        }
        lines.append(String(localized: "Places like these are usually open at these times"))
        return lines
    }

    func isLast(_ step: PlanStep) -> Bool {
        steps.last?.id == step.id && steps.count > 1
    }

    func walkLine(before step: PlanStep) -> String? {
        guard let index = steps.firstIndex(where: { $0.id == step.id }), index > 0 else { return nil }
        return PlanStep.walkLine(from: steps[index - 1], to: step)
    }

    func meta(for step: PlanStep) -> String? {
        guard let venue = step.venue else { return nil }
        var parts = step.role == nil ? [String(localized: venue.category.label)] : []
        if let area = venue.address?.split(separator: ",").first.map(String.init) {
            parts.append(area)
        }
        if showsDistanceFromYou {
            parts.append(String(localized: "\(venue.distanceText) away"))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

extension PlanStep {
    var endTimeText: String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.timeZone = timeZone
        return endTime.formatted(style)
    }

    static func walkLine(from previous: PlanStep, to step: PlanStep) -> String? {
        guard let from = previous.venue, let to = step.venue else { return nil }
        let metres = from.distance(to: to)
        let distance = EveningPlan.format(metres)
        guard metres <= Venue.walkableMetres else { return String(localized: "\(distance) · a short ride") }
        return String(localized: "\(Venue.walkingMinutes(for: metres)) min walk · \(distance)")
    }
}

nonisolated extension Venue {
    static let walkableMetres: Double = 2_500

    var callURL: URL? {
        phone.flatMap { URL(string: "tel:\($0.filter { !$0.isWhitespace })") }
    }

    static func walkingMinutes(for metres: Double) -> Int {
        max(1, Int((metres / 80).rounded()))
    }

    func distance(to other: Venue) -> Double {
        CLLocation(latitude: latitude, longitude: longitude)
            .distance(from: CLLocation(latitude: other.latitude, longitude: other.longitude))
    }
}
