//
//  Screen.swift
//  Planout
//

import Foundation

enum Screen: String, CaseIterable, Hashable, Sendable {
    case splash, onboarding, signin
    case home
    case when, who, mood, kind, ownWords, spend, range, note, summary
    case loading, result
    case explore, paywall, profile

    var isQuestion: Bool {
        switch self {
        case .when, .who, .mood, .kind, .ownWords, .spend, .range, .note: true
        default: false
        }
    }
    var isPlanFlow: Bool { isQuestion || self == .summary || self == .loading || self == .result }
}

enum AppTab: Hashable {
    case home, plan, explore, profile
}
