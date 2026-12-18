//
//  PlanData.swift
//  Planout
//

import SwiftUI

protocol FixtureItem: Identifiable, Hashable {}

extension FixtureItem {
    static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

enum OnboardingArt {
    case horizon, onePlan, city, nextCard
}

struct OnboardingPage: FixtureItem {
    let id = UUID()
    let kicker: LocalizedStringResource
    let art: OnboardingArt
    let title: LocalizedStringResource
    let subtitle: LocalizedStringResource
    let cta: LocalizedStringResource
}

struct MoodBoard: FixtureItem {
    let id = UUID()
    let icon: Icon
    let mood: MoodType
    let title: LocalizedStringResource
    let subtitle: LocalizedStringResource
    let from: Color
    let to: Color
}

enum PlanData {

    static let onboarding: [OnboardingPage] = [
        OnboardingPage(kicker: "The problem", art: .horizon,
                       title: "Your evening, decided in seconds.",
                       subtitle: "Tell us how you feel. We'll handle the rest.", cta: "Next"),
        OnboardingPage(kicker: "One plan", art: .onePlan,
                       title: "One plan. Not ten options.",
                       subtitle: "Planout picks the best evening for your mood, company, and budget.", cta: "Next"),
        OnboardingPage(kicker: "Your city", art: .city,
                       title: "Real places, right around you.",
                       subtitle: "Planout builds your evening from what's actually nearby.", cta: "Next"),
        OnboardingPage(kicker: "Your call", art: .nextCard,
                       title: "Don't like it? One tap for another.",
                       subtitle: "Swap a single stop or rebuild the whole evening — and set how far you're willing to go.", cta: "Let's plan tonight"),
    ]

    static let boards: [MoodBoard] = [
        MoodBoard(icon: Icons.couple, mood: .romantic, title: "Romantic evening",
                  subtitle: "Slow, warm, two people",
                  from: Theme.Palette.rose, to: Theme.Palette.plumDeep),
        MoodBoard(icon: Icons.candle, mood: .tired, title: "Solo recharge",
                  subtitle: "Quiet night, no plans to cancel",
                  from: Theme.Palette.navy, to: Theme.Palette.navyDeep),
        MoodBoard(icon: Icons.music, mood: .social, title: "Big night out",
                  subtitle: "Friends, music, late",
                  from: Theme.Palette.plumDeep, to: Theme.Palette.plumNight),
        MoodBoard(icon: Icons.sparkle, mood: .celebratory, title: "Something to celebrate",
                  subtitle: "Make it feel like an occasion",
                  from: Theme.Palette.forest, to: Theme.Palette.forestDeep),
    ]
}
