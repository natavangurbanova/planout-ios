//
//  EveningPlan+Sharing.swift
//  Planout
//

import Foundation

nonisolated extension EveningPlan {
    var forSharing: EveningPlan {
        let origin = venues.first?.coordinate
        let shared = steps.map { step in
            PlanStep(
                id: step.id, kind: step.kind, title: step.title, detail: step.detail,
                hopDetail: step.hopDetail, suggestion: step.suggestion,
                venue: origin.flatMap { step.venue?.measured(from: $0) } ?? step.venue,
                suggestedTime: step.suggestedTime, activity: step.activity,
                timeZoneID: step.timeZoneID, why: step.why, estimatedCost: step.estimatedCost,
                costNote: step.costNote, role: step.role,
                backup: origin.flatMap { step.backup?.measured(from: $0) } ?? step.backup
            )
        }
        return EveningPlan(
            id: id, title: title, company: company, mood: mood, budget: budget, range: range,
            locationName: locationName, steps: shared, createdAt: createdAt, measuredFromYou: false,
            summary: summary, totalEstimate: totalEstimate, currency: currency, fitsBudget: fitsBudget,
            budgetLimit: budgetLimit, people: people, comparedCount: comparedCount
        )
    }

    var linkKey: String {
        ([id.uuidString] + steps.map { $0.venue?.id ?? $0.id }).joined(separator: "|")
    }

    var isUpcoming: Bool {
        EveningDay.start(of: steps.first?.suggestedTime ?? createdAt) >= EveningDay.start(of: .now)
    }
}
