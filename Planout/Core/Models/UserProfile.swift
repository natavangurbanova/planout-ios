//
//  UserProfile.swift
//  Planout
//

import Foundation
import SwiftData

@Model
final class UserProfile {

    @Attribute(.unique) var id: String

    var providerRaw: String
    var email: String?
    var displayName: String?
    var createdAt: Date
    var lastSignInAt: Date
    var defaultCompanyRaw: String = ""
    var defaultMoodRaw: String = ""
    var defaultBudgetRaw: String = ""
    var defaultRangeRaw: String = ""

    var provider: AuthProvider {
        AuthProvider(rawValue: providerRaw) ?? .apple
    }

    var defaultCompany: CompanyType? {
        get { CompanyType(rawValue: defaultCompanyRaw) }
        set { defaultCompanyRaw = newValue?.rawValue ?? "" }
    }

    var defaultMood: MoodType? {
        get { MoodType(rawValue: defaultMoodRaw) }
        set { defaultMoodRaw = newValue?.rawValue ?? "" }
    }

    var defaultBudget: BudgetType? {
        get { BudgetType(rawValue: defaultBudgetRaw) }
        set { defaultBudgetRaw = newValue?.rawValue ?? "" }
    }

    var defaultRange: PlanRange? {
        get { PlanRange(rawValue: defaultRangeRaw) }
        set { defaultRangeRaw = newValue?.rawValue ?? "" }
    }

    init(user: AuthenticatedUser, now: Date = .now) {
        self.id = user.id
        self.providerRaw = user.provider.rawValue
        self.email = user.email
        self.displayName = user.displayName
        self.createdAt = now
        self.lastSignInAt = now
    }

    func merge(_ user: AuthenticatedUser, now: Date = .now) {
        email = user.email ?? email
        displayName = user.displayName ?? displayName
        lastSignInAt = now
    }

    var asAuthenticatedUser: AuthenticatedUser {
        AuthenticatedUser(
            id: id, provider: provider, email: email, displayName: displayName
        )
    }
}
