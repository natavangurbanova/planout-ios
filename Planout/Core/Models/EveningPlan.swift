//
//  EveningPlan.swift
//  Planout
//

import CoreLocation
import Foundation

nonisolated enum PlanStepKind: String, Sendable, Codable {
    case eat, then, windDown

    var label: LocalizedStringResource {
        switch self {
        case .eat: "First, eat"
        case .then: "Then"
        case .windDown: "Wind down"
        }
    }
}

nonisolated struct PlanStep: Identifiable, Equatable, Sendable, Codable {
    let id: String
    let kind: PlanStepKind
    let title: String
    let detail: String?
    var hopDetail: String?
    var suggestion: String?
    let venue: Venue?
    let suggestedTime: Date
    let activity: PlanActivity
    var timeZoneID: String? = nil
    var why: String? = nil
    var estimatedCost: Double? = nil
    var costNote: String? = nil
    var role: StopRole? = nil
    var backup: Venue? = nil

    var duration: TimeInterval {
        role.map { Double($0.minutes) * 60 } ?? PlanGenerator.stepGap
    }

    var endTime: Date { suggestedTime.addingTimeInterval(duration) }

    var timeZone: TimeZone {
        timeZoneID.flatMap(TimeZone.init(identifier:)) ?? .current
    }

    var timeText: String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.timeZone = timeZone
        return suggestedTime.formatted(style)
    }
}

nonisolated struct EveningPlan: Identifiable, Equatable, Sendable, Codable {
    let id: UUID
    let title: String
    let company: CompanyType
    let mood: MoodType
    let budget: BudgetType
    var range: PlanRange = .ride
    let locationName: String
    let steps: [PlanStep]
    var createdAt: Date = .now
    var measuredFromYou: Bool?
    var summary: String? = nil
    var totalEstimate: Double? = nil
    var currency: String? = nil
    var fitsBudget: Bool? = nil
    var budgetLimit: Double? = nil
    var people: Int? = nil
    var comparedCount: Int? = nil

    var showsDistanceFromYou: Bool { measuredFromYou == true }

    var totalText: String? {
        guard let totalEstimate else { return nil }
        guard totalEstimate > 0 else { return String(localized: "Free") }
        return money(totalEstimate)
    }

    func money(_ amount: Double) -> String {
        amount.formatted(.currency(code: currency ?? Locale.current.currency?.identifier ?? "USD").precision(.fractionLength(0)))
    }

    var walkingMetres: Double { hops.reduce(0, +) }

    var activity: PlanActivity {
        steps.first?.activity ?? .nightIn
    }

    var meta: String {
        [
            String(localized: company.companionLabel).localizedCapitalized,
            String(localized: budget.label),
            locationName,
        ].joined(separator: " · ")
    }

    var venues: [Venue] {
        steps.compactMap(\.venue)
    }

    var reachLine: LocalizedStringResource? {
        guard showsDistanceFromYou else {
            guard let longestHop = hops.max() else { return nil }
            return longestHop <= 1_000
                ? "Every stop is a short walk from the last."
                : "Longest hop between stops: \(Self.format(longestHop))."
        }
        guard let furthest = venues.map(\.distance).max() else { return nil }
        let fromYou = Self.format(furthest)

        guard let longestHop = hops.max() else {
            return "\(fromYou) from you."
        }
        return longestHop <= 1_000
            ? "\(fromYou) from you, and every stop is a short walk from the last."
            : "\(fromYou) from you. Longest hop between stops: \(Self.format(longestHop))."
    }

    var hops: [Double] {
        let places = steps.compactMap(\.venue)
        guard places.count > 1 else { return [] }
        return zip(places, places.dropFirst()).map { first, second in
            CLLocation(latitude: first.latitude, longitude: first.longitude)
                .distance(from: CLLocation(latitude: second.latitude, longitude: second.longitude))
        }
    }

    static func format(_ metres: Double) -> String {
        Measurement(value: metres, unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .road))
    }
}
