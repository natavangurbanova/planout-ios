//
//  PlanProblem.swift
//  Planout
//

import Foundation

nonisolated enum PlanProblem: Equatable {
    case noLocation
    case offline
    case noMatch([PlanFix])
    case lateNight
    case anchorClosed(String)
    case freeLimit
}

nonisolated struct PlanFix: Hashable, Identifiable, Sendable {
    enum Action: Hashable, Sendable {
        case raiseBudget(Int?)
        case widenRange(PlanRange)
        case fewerStops
        case nightIn
    }

    let action: Action
    var label: String?

    var id: String { "\(action)" }
}

extension PlanFix {
    var icon: Icon {
        switch action {
        case .raiseBudget: Icons.sparkle
        case .widenRange: Icons.compass
        case .fewerStops: Icons.minus
        case .nightIn: Icons.couch
        }
    }

    var title: LocalizedStringResource {
        if let label { return "\(label)" }
        switch action {
        case .raiseBudget(let amount?):
            return "Raise budget to \(BudgetText.symbol)\(amount)"
        case .raiseBudget(nil):
            return "Spend a little more"
        case .widenRange(let range):
            return range == .city ? "Look further out" : "Allow a short ride"
        case .fewerStops:
            return "Fewer stops"
        case .nightIn:
            return "Plan a night in instead"
        }
    }

    var detail: LocalizedStringResource {
        switch action {
        case .raiseBudget: "More places fit a slightly bigger budget"
        case .widenRange: "More choice a few minutes further away"
        case .fewerStops: "One or two places instead of three"
        case .nightIn: "Cook, a film, a short walk — free"
        }
    }
}
