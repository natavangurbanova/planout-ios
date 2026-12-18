//
//  PlanBrief.swift
//  Planout
//

import Foundation

nonisolated struct PlanBrief: Sendable {
    var company: CompanyType
    var mood: MoodType
    var budget: BudgetType
    var range: PlanRange
    var people: Int
    var kinds: [EveningKind] = []
    var vibes: [Vibe] = []
    var spend: SpendLevel?
    var exact: ExactAmount?
    var currency: String = Locale.current.currency?.identifier ?? "USD"
    var ownWords: String = ""
    var note: String = ""
    var start: Date?
    var end: Date?
    var length: EveningLength = .full
    var shape: [StopRole]?
    var stopTimes: [StopRole: Date] = [:]

    var isFree: Bool { spend == .free }
    var isLastStop: Bool { kinds == [.drinks] }

    init(draft: PlanDraft) {
        company = draft.company ?? .partner
        mood = draft.plannerMood
        budget = draft.plannerBudget
        range = draft.range ?? .ride
        people = draft.people
        kinds = EveningKind.allCases.filter(draft.kinds.contains)
        vibes = Vibe.allCases.filter(draft.vibes.contains)
        spend = draft.spend
        exact = draft.exact
        currency = draft.exact?.currencyCode ?? BudgetText.fallbackCurrency
        ownWords = draft.ownWords
        note = draft.note
        start = draft.startTime == nil ? nil : draft.start()
        end = draft.end
        length = draft.eveningLength
        shape = draft.shape
        stopTimes = draft.stopTimes ?? [:]
    }

    init(plan: EveningPlan) {
        company = plan.company
        mood = plan.mood
        budget = plan.budget
        range = plan.range
        people = plan.people ?? 2
    }
}
