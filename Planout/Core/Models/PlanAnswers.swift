//
//  PlanAnswers.swift
//  Planout
//

import SwiftUI

nonisolated enum CompanyType: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case solo, partner, friends, family

    var id: String { rawValue }

    var label: LocalizedStringResource {
        switch self {
        case .solo: "Just me"
        case .partner: "Partner"
        case .friends: "Friends"
        case .family: "Family"
        }
    }

    var companionLabel: LocalizedStringResource {
        switch self {
        case .solo: "solo"
        case .partner: "with partner"
        case .friends: "with friends"
        case .family: "with family"
        }
    }

    var icon: Icon {
        switch self {
        case .solo: Icons.person
        case .partner: Icons.couple
        case .friends: Icons.friends
        case .family: Icons.family
        }
    }
}

nonisolated enum MoodType: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case tired, relaxed, social, energetic, celebratory, romantic

    var id: String { rawValue }

    var label: LocalizedStringResource {
        switch self {
        case .tired: "Low-key"
        case .relaxed: "Relaxed"
        case .social: "Lively"
        case .energetic: "Active"
        case .celebratory: "Celebration"
        case .romantic: "Romantic"
        }
    }

    var detail: LocalizedStringResource {
        switch self {
        case .tired: "Short and easy"
        case .relaxed: "No rush"
        case .social: "People and noise"
        case .energetic: "Up and doing"
        case .celebratory: "Make it big"
        case .romantic: "Just you two"
        }
    }

    static func choices(for company: CompanyType?) -> [MoodType] {
        company == .partner || company == nil ? allCases : allCases.filter { $0 != .romantic }
    }

    var icon: Icon {
        switch self {
        case .tired: Icons.moon
        case .relaxed: Icons.leaf
        case .social: Icons.friends
        case .energetic: Icons.bolt
        case .celebratory: Icons.sparkle
        case .romantic: Icons.couple
        }
    }
}

nonisolated enum BudgetType: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case stayIn, light, allOut

    var id: String { rawValue }

    var label: LocalizedStringResource {
        switch self {
        case .stayIn: "Stay in"
        case .light: "Keep it light"
        case .allOut: "Go all out"
        }
    }

    var note: LocalizedStringResource {
        switch self {
        case .stayIn: "Free · nothing to book"
        case .light: "$ · an easy night"
        case .allOut: "$$+ · the full evening"
        }
    }

    var icon: Icon {
        switch self {
        case .stayIn: Icons.home
        case .light: Icons.cup
        case .allOut: Icons.sparkle
        }
    }
}

nonisolated enum PlanRange: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case walk, ride, city

    var id: String { rawValue }

    var radius: Double {
        switch self {
        case .walk: 1_500
        case .ride: 6_000
        case .city: 25_000
        }
    }

    var searchRadius: Double { min(radius, 10_000) }

    var label: LocalizedStringResource {
        switch self {
        case .walk: "Keep it walkable"
        case .ride: "A short ride is fine"
        case .city: "Go further for the best"
        }
    }

    var distanceText: String {
        Measurement(value: searchRadius, unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .road))
    }

    var note: LocalizedStringResource {
        switch self {
        case .walk: "Within about \(distanceText) — a few streets"
        case .ride: "Up to \(distanceText) — a taxi or a few metro stops"
        case .city: "Up to \(distanceText) — distance doesn't matter"
        }
    }

    var icon: Icon {
        switch self {
        case .walk: Icons.walk
        case .ride: Icons.pin
        case .city: Icons.compass
        }
    }

    var shortLabel: LocalizedStringResource {
        switch self {
        case .walk: "Walkable"
        case .ride: "Short ride ok"
        case .city: "Further out"
        }
    }

    var wider: PlanRange? {
        switch self {
        case .walk: .ride
        case .ride: .city
        case .city: nil
        }
    }
}
