//
//  SavedPlan.swift
//  Planout
//

import Foundation
import SwiftData

@Model
final class SavedPlan {
    var id: UUID = UUID()
    var ownerID: String = ""
    var title: String = ""
    var activityRaw: String = PlanActivity.nightIn.rawValue
    var companyRaw: String = CompanyType.partner.rawValue
    var moodRaw: String = MoodType.relaxed.rawValue
    var budgetRaw: String = BudgetType.light.rawValue
    var createdAt: Date = Date.now
    var acceptedAt: Date?

    init(
        ownerID: String,
        title: String,
        activity: PlanActivity,
        company: CompanyType,
        mood: MoodType,
        budget: BudgetType,
        createdAt: Date = .now
    ) {
        self.ownerID = ownerID
        self.title = title
        self.activityRaw = activity.rawValue
        self.companyRaw = company.rawValue
        self.moodRaw = mood.rawValue
        self.budgetRaw = budget.rawValue
        self.createdAt = createdAt
    }

    var activity: PlanActivity { PlanActivity(rawValue: activityRaw) ?? .nightIn }
    var company: CompanyType { CompanyType(rawValue: companyRaw) ?? .partner }
    var mood: MoodType { MoodType(rawValue: moodRaw) ?? .relaxed }
    var budget: BudgetType { BudgetType(rawValue: budgetRaw) ?? .light }
}

nonisolated enum PlanActivity: String, Codable, CaseIterable, Sendable {
    case cinema, dinner, walk, nightIn, drinks, music, culture

    var label: LocalizedStringResource {
        switch self {
        case .cinema: "Cinema"
        case .dinner: "Dinner out"
        case .walk: "Walk"
        case .nightIn: "Night in"
        case .drinks: "Drinks"
        case .music: "Live music"
        case .culture: "Culture"
        }
    }

    var icon: Icon {
        switch self {
        case .cinema: Icons.film
        case .dinner: Icons.dine
        case .walk: Icons.walk
        case .nightIn: Icons.couch
        case .drinks: Icons.cup
        case .music: Icons.music
        case .culture: Icons.film
        }
    }

    var shortLabel: LocalizedStringResource {
        switch self {
        case .cinema: "Film"
        case .dinner: "Dinner"
        case .walk: "Walk"
        case .nightIn: "Home"
        case .drinks: "Drinks"
        case .music: "Music"
        case .culture: "Culture"
        }
    }
}
