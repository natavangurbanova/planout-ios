//
//  PlanDraft.swift
//  Planout
//

import SwiftUI

nonisolated enum EveningKind: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case dinner, bite, drinks, chill, activity, surprise

    var id: String { rawValue }

    var label: LocalizedStringResource {
        switch self {
        case .dinner: "Dinner"
        case .bite: "A bite"
        case .drinks: "Drinks"
        case .chill: "Just chill"
        case .activity: "Activity"
        case .surprise: "Surprise me"
        }
    }

    var icon: Icon {
        switch self {
        case .dinner: Icons.dine
        case .bite: Icons.cup
        case .drinks: Icons.wine
        case .chill: Icons.couch
        case .activity: Icons.film
        case .surprise: Icons.sparkle
        }
    }
}

nonisolated enum Vibe: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case cosy, quiet, lively, liveMusic, outdoors, rooftop, hiddenGem, familyFriendly, vegetarian

    var id: String { rawValue }

    var label: LocalizedStringResource {
        switch self {
        case .cosy: "Cosy"
        case .quiet: "Quiet"
        case .lively: "Lively"
        case .liveMusic: "Live music"
        case .outdoors: "Outdoors"
        case .rooftop: "Rooftop"
        case .hiddenGem: "Hidden gem"
        case .familyFriendly: "Family-friendly"
        case .vegetarian: "Veggie"
        }
    }
}

nonisolated enum SpendLevel: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case free, easy, comfortable, treat

    var id: String { rawValue }

    var label: LocalizedStringResource {
        switch self {
        case .free: "Free"
        case .easy: "Easy"
        case .comfortable: "Comfortable"
        case .treat: "Treat yourselves"
        }
    }

    var note: LocalizedStringResource {
        switch self {
        case .free: "Walks, views, nothing to pay"
        case .easy: "A coffee, a bite, a drink"
        case .comfortable: "A proper dinner out"
        case .treat: "The full evening, no counting"
        }
    }

    var icon: Icon {
        switch self {
        case .free: Icons.sunset
        case .easy: Icons.cup
        case .comfortable: Icons.dine
        case .treat: Icons.sparkle
        }
    }

    var weight: Int {
        switch self {
        case .free: 0
        case .easy: 1
        case .comfortable: 2
        case .treat: 3
        }
    }
}

nonisolated struct ExactAmount: Codable, Hashable, Sendable {
    var amount: Int
    var perPerson: Bool
    var currency: String?

    var currencyCode: String { currency ?? BudgetText.fallbackCurrency }
}

nonisolated struct PlanDraft: Codable, Hashable, Sendable {
    var company: CompanyType?
    var groupSize: Int = 4
    var mood: MoodType?
    var kinds: Set<EveningKind> = []
    var ownWords: String = ""
    var vibes: Set<Vibe> = []
    var spend: SpendLevel?
    var exact: ExactAmount?
    var range: PlanRange?
    var note: String = ""
    var nightIn = false
    var startTime: Date?
    var endTime: Date?
    var length: EveningLength?
    var shape: [StopRole]?
    var stopTimes: [StopRole: Date]?
    var hasChosenDay = false

    static let maxStops = 4
    static let groupSizes = 2...10

    var people: Int {
        switch company {
        case .solo: 1
        case .friends, .family: groupSize
        default: 2
        }
    }

    var plannerMood: MoodType {
        if let mood { return mood }
        switch company {
        case .friends: return .social
        case .family: return .relaxed
        default: return .relaxed
        }
    }

    var plannerBudget: BudgetType {
        if nightIn { return .stayIn }
        if let exact {
            let each = exact.perPerson ? exact.amount : exact.amount / max(people, 1)
            return each >= 30 ? .allOut : .light
        }
        switch spend {
        case .comfortable, .treat: return .allOut
        default: return .light
        }
    }

    var hasAnyAnswer: Bool {
        company != nil || mood != nil || !kinds.isEmpty || !ownWords.isEmpty || !vibes.isEmpty
            || spend != nil || exact != nil || range != nil || !note.isEmpty || nightIn || hasChosenDay
    }

    var budgetLimit: Double? {
        guard let exact else { return nil }
        return Double(exact.perPerson ? exact.amount * people : exact.amount)
    }

    var eveningLength: EveningLength {
        length ?? (mood == .tired ? .two : .full)
    }

    var hasBudget: Bool { spend != nil || exact != nil }

    func start(now: Date = .now, calendar: Calendar = .current) -> Date {
        if let startTime, startTime > now.addingTimeInterval(-15 * 60) { return startTime }
        return PlanGenerator.firstStart(now: now, calendar: calendar)
    }

    var end: Date? {
        guard let endTime, endTime > start().addingTimeInterval(30 * 60) else { return nil }
        return endTime
    }
}

nonisolated enum PlanPreset: String, CaseIterable, Identifiable, Sendable {
    case dateNight, friends, chill, somethingNew

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .dateNight: "Date night"
        case .friends: "Out with friends"
        case .chill: "Chill and talk"
        case .somethingNew: "Something new"
        }
    }

    var subtitle: LocalizedStringResource {
        switch self {
        case .dateNight: "Two · Romantic"
        case .friends: "Friends · Lively"
        case .chill: "A drink · Quiet"
        case .somethingNew: "Surprise me"
        }
    }

    var icon: Icon {
        switch self {
        case .dateNight: Icons.couple
        case .friends: Icons.friends
        case .chill: Icons.cup
        case .somethingNew: Icons.sparkle
        }
    }

    func apply(to draft: inout PlanDraft) {
        switch self {
        case .dateNight:
            draft.company = .partner
            draft.mood = .romantic
        case .friends:
            draft.company = .friends
            draft.mood = .social
        case .chill:
            draft.kinds = [.chill]
            draft.vibes = [.quiet]
        case .somethingNew:
            draft.kinds = [.surprise]
        }
    }
}

extension SpendLevel {
    init?(_ budget: BudgetType?) {
        switch budget {
        case .stayIn: self = .free
        case .light: self = .easy
        case .allOut: self = .treat
        case nil: return nil
        }
    }
}
