//
//  RouterStorage.swift
//  Planout
//

import Foundation

nonisolated struct RouterStorage {
    private enum Key {
        static let screen = "planout.lastScreen"
        static let planned = "planout.planned"
        static let accepted = "planout.accepted"
        static let hasSeenOnboarding = "planout.hasSeenOnboarding"
        static let draft = "planout.draft"
        static let planStage = "planout.planStage"
        static let lastActive = "planout.lastActive"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var screen: Screen? {
        defaults.string(forKey: Key.screen).flatMap(Screen.init(rawValue:))
    }

    var planStage: Screen? {
        defaults.string(forKey: Key.planStage).flatMap(Screen.init(rawValue:))
    }

    var lastActive: Date? {
        get { defaults.object(forKey: Key.lastActive) as? Date }
        nonmutating set { defaults.set(newValue, forKey: Key.lastActive) }
    }

    var planned: Bool { defaults.bool(forKey: Key.planned) }
    var accepted: Bool { defaults.bool(forKey: Key.accepted) }

    var hasSeenOnboarding: Bool {
        get { defaults.bool(forKey: Key.hasSeenOnboarding) }
        nonmutating set { defaults.set(newValue, forKey: Key.hasSeenOnboarding) }
    }

    var draft: PlanDraft? {
        defaults.data(forKey: Key.draft).flatMap { try? JSONDecoder().decode(PlanDraft.self, from: $0) }
    }

    func save(_ draft: PlanDraft) {
        if let data = try? JSONEncoder().encode(draft) {
            defaults.set(data, forKey: Key.draft)
        }
    }

    func save(screen: Screen, planned: Bool, accepted: Bool, planStage: Screen) {
        defaults.set(screen.rawValue, forKey: Key.screen)
        defaults.set(planned, forKey: Key.planned)
        defaults.set(accepted, forKey: Key.accepted)
        defaults.set(planStage.rawValue, forKey: Key.planStage)
    }
}
