//
//  SwapViewModel.swift
//  Planout
//

import Foundation

@Observable
@MainActor
final class SwapViewModel {

    enum Order: String, CaseIterable, Identifiable {
        case similar, closer

        var id: String { rawValue }

        var label: LocalizedStringResource {
            switch self {
            case .similar: "Similar"
            case .closer: "Closer"
            }
        }
    }

    let step: PlanStep
    private(set) var options: [Venue] = []
    private(set) var isLoading = true
    private(set) var anchor: Venue?
    var order = Order.similar
    var chosen: Venue?

    init(step: PlanStep) {
        self.step = step
    }

    var sorted: [Venue] {
        guard order == .closer else { return options }
        return options.sorted { distance(to: $0) < distance(to: $1) }
    }

    var canConfirm: Bool { chosen != nil }

    func load(plans: PlanStore, location: PlanLocation?) async {
        anchor = plans.neighbour(of: step)
        options = await plans.alternatives(for: step, location: location)
        chosen = options.first
        isLoading = false
    }

    func confirm(plans: PlanStore, location: PlanLocation?) -> Bool {
        guard let chosen else { return false }
        plans.replace(step, with: chosen, location: location)
        return true
    }

    func meta(for venue: Venue) -> String {
        let label = String(localized: venue.category.label)
        guard let anchor else { return label }
        let metres = distance(to: venue)
        return metres <= Venue.walkableMetres
            ? String(localized: "\(label) · \(Venue.walkingMinutes(for: metres)) min walk from \(anchor.name)")
            : String(localized: "\(label) · \(EveningPlan.format(metres)) from \(anchor.name)")
    }

    private func distance(to venue: Venue) -> Double {
        guard let anchor else { return venue.distance }
        return anchor.distance(to: venue)
    }
}
