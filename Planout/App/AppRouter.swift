//
//  AppRouter.swift
//  Planout
//

import SwiftUI

@Observable
@MainActor
final class AppRouter {

    var screen: Screen = .splash
    var onboardingPage: Int = 0
    var draft = PlanDraft() {
        didSet { persistDraft() }
    }
    var planIndex: Int = 0
    var accepted: Bool = false
    var planned: Bool = false

    private(set) var paywallOrigin: Screen = .home
    private var resumesPlanAfterUpgrade = false

    private(set) var planStage: Screen = .when
    private(set) var planOrigin: Screen = .home
    private(set) var returnsToSummary = false

    var who: CompanyType? { draft.company }
    var mood: MoodType? { draft.mood }
    var budget: BudgetType? { draft.hasBudget || draft.nightIn ? draft.plannerBudget : nil }
    var range: PlanRange? {
        get { draft.range }
        set { draft.range = newValue }
    }

    var tab: AppTab {
        switch screen {
        case .explore: .explore
        case .profile: .profile
        case _ where screen.isPlanFlow: .plan
        default: .home
        }
    }

    func select(_ tab: AppTab) {
        guard tab != self.tab else { return }
        switch tab {
        case .home: go(.home)
        case .plan: hasPlanInProgress || planStage == .result ? go(planStage) : startPlan()
        case .explore: go(.explore)
        case .profile: go(.profile)
        }
    }

    var anchorVenue: Venue?

    var library: PlanLibrary?
    var entitlements: EntitlementStore?

    private var deferredTask: Task<Void, Never>?

    var showSignOff: Bool { screen == .home && planned && accepted }

    var flowSteps: [Screen] {
        [.when, .who, .mood, .kind, .spend, .range]
    }

    var outline: EveningBlueprint {
        EveningBlueprint(draft: draft, around: anchorVenue)
    }

    func stepNumber(of screen: Screen) -> Int {
        let target = screen == .ownWords ? .kind : screen
        return (flowSteps.firstIndex(of: target) ?? flowSteps.count - 1) + 1
    }

    var hasPlanInProgress: Bool {
        (planStage.isQuestion || planStage == .summary) && draft.hasAnyAnswer
    }

    var answeredSteps: Int {
        flowSteps.filter { isAnswered($0) }.count
    }

    var nextOpenStep: Screen {
        flowSteps.first { !isAnswered($0) } ?? .summary
    }

    func isAnswered(_ step: Screen) -> Bool {
        switch step {
        case .when: draft.hasChosenDay
        case .who: draft.company != nil
        case .mood: draft.mood != nil
        case .kind, .ownWords: !draft.kinds.isEmpty || !draft.ownWords.isEmpty || draft.nightIn
        case .spend: draft.hasBudget
        case .range: draft.range != nil
        case .note: !draft.note.isEmpty
        default: false
        }
    }

    private let storage = RouterStorage()

    private func persistDraft() {
        storage.save(draft)
    }

    private func persist() {
        storage.save(screen: screen, planned: planned, accepted: accepted, planStage: planStage)
    }

    var hasSeenOnboarding: Bool {
        storage.hasSeenOnboarding
    }

    private var restorableScreen: Screen {
        resumesDirectly && storage.screen == .result && hasStoredPlan ? .result : .home
    }

    private var hasStoredPlan = false

    func restore(isSignedIn: Bool, hasPlan: Bool, now: Date = .now) {
        hasStoredPlan = hasPlan
        resumesDirectly = lastSeen.map { now.timeIntervalSince($0) < Self.quickReturn } ?? false
        planned = storage.planned && hasPlan
        accepted = storage.accepted && planned

        if var stored = storage.draft {
            if let start = stored.startTime, start < .now {
                stored.startTime = nil
                stored.endTime = nil
            }
            draft = stored
        }
        if let stage = storage.planStage,
           (stage.isQuestion || stage == .summary) && draft.hasAnyAnswer || stage == .result && hasPlan {
            planStage = stage
        }

        guard isSignedIn else { return }
        pendingRestore = restorableScreen
    }

    private(set) var pendingRestore: Screen?
    private(set) var resumesDirectly = false
    @ObservationIgnored private let lastSeen = RouterStorage().lastActive

    private static let quickReturn: TimeInterval = 10 * 60

    func markActive(now: Date = .now) {
        storage.lastActive = now
    }

    func consumeRestore() -> Screen? {
        defer { pendingRestore = nil }
        return pendingRestore
    }

    func go(_ requested: Screen) {
        cancelTimers()

        let destination = requested == .loading && hasUsedFreeAllowance ? .paywall : requested

        if destination == .paywall, screen != .paywall {
            paywallOrigin = switch screen {
            case .home, .profile, .result: screen
            case _ where screen.isPlanFlow: .summary
            default: .home
            }
            resumesPlanAfterUpgrade = requested == .loading
            Telemetry.log(.paywallShown, ["from": screen.rawValue])
        }

        if screen == .onboarding, destination != .onboarding {
            storage.hasSeenOnboarding = true
        }

        pendingRestore = nil
        let isNewPlan = destination == .result && screen == .loading
        withAnimation(Theme.Motion.standard) {
            if destination.isPlanFlow { planStage = destination }
            screen = destination
            if isNewPlan { accepted = false }
        }
        persist()
    }

    private var hasUsedFreeAllowance: Bool {
        guard let library, entitlements?.status == .free else { return false }
        return library.remainingFreePlans() == 0
    }

    private var preferred: (company: CompanyType?, mood: MoodType?, budget: BudgetType?, range: PlanRange?)
        = (nil, nil, nil, nil)

    func applyDefaults(from profile: UserProfile) {
        preferred = (profile.defaultCompany, profile.defaultMood, profile.defaultBudget, profile.defaultRange)
    }

    func startPlan(_ preset: PlanPreset? = nil, mood chosenMood: MoodType? = nil, around venue: Venue? = nil) {
        if [.home, .explore, .profile].contains(screen) { planOrigin = screen }
        var fresh = PlanDraft()
        fresh.company = preferred.company
        fresh.spend = SpendLevel(preferred.budget == .stayIn ? nil : preferred.budget)
        fresh.range = preferred.range
        if let chosenMood { fresh.mood = chosenMood }
        preset?.apply(to: &fresh)
        draft = fresh
        Telemetry.log(.planStarted, ["quick_start": preset != nil || chosenMood != nil])
        anchorVenue = venue
        planIndex = 0
        returnsToSummary = false
        go(preset == nil && chosenMood == nil ? .when : nextOpenStep)
    }

    func edit(_ step: Screen) {
        returnsToSummary = true
        go(step)
    }

    func update(_ change: (inout PlanDraft) -> Void) {
        withAnimation(Theme.Motion.quick) { change(&draft) }
    }

    func advance(from step: Screen, after delay: Bool = false) {
        let next = destination(after: step)
        guard delay else { return go(next) }
        deferredTask = Task { [weak self] in
            try? await Task.sleep(for: Theme.Motion.advanceDelay)
            guard !Task.isCancelled else { return }
            self?.go(next)
        }
    }

    private func destination(after step: Screen) -> Screen {
        if returnsToSummary { return .summary }
        if step == .ownWords { return .spend }
        if step == .kind, draft.nightIn { return .summary }
        let steps = flowSteps
        guard let index = steps.firstIndex(of: step), index + 1 < steps.count else { return .summary }
        return steps[index + 1]
    }

    func planTomorrow() {
        startPlan()
        draft.planTomorrow()
        go(nextOpenStep)
    }

    func stopPlanning() {
        Telemetry.log(.planStopped, ["step": planStage.rawValue])
        cancelTimers()
        draft = PlanDraft()
        anchorVenue = nil
        returnsToSummary = false
        planStage = planned ? .result : .when
        go(planOrigin)
    }

    func openKeptPlan() {
        accepted = true
        go(.result)
    }

    func openSharedPlan() {
        library?.forgetLast()
        returnsToSummary = false
        planned = true
        accepted = true
        go(.result)
    }

    func reviewPlan() {
        returnsToSummary = false
        go(.summary)
    }

    func reset() {
        cancelTimers()
        pendingRestore = nil
        planned = false
        accepted = false
        planIndex = 0
        onboardingPage = 0
        draft = PlanDraft()
        planStage = .when
        returnsToSummary = false
        preferred = (nil, nil, nil, nil)
    }

    func upgradeToKeepPlanning() {
        go(.paywall)
        resumesPlanAfterUpgrade = true
    }

    func closePaywall(upgraded: Bool) {
        go(upgraded && resumesPlanAfterUpgrade ? .loading : paywallOrigin)
    }

    func back() {
        if returnsToSummary, screen.isQuestion, screen != .ownWords {
            return go(.summary)
        }
        switch screen {
        case .ownWords: go(.kind)
        case .summary: go(draft.nightIn ? .kind : flowSteps.last ?? .range)
        case .note: go(.summary)
        case .loading: go(.summary)
        case _ where screen.isQuestion:
            let steps = flowSteps
            if let index = steps.firstIndex(of: screen), index > 0 {
                go(steps[index - 1])
            } else {
                go(planOrigin)
            }
        default: go(.home)
        }
    }

    func advanceOnboarding() {
        if onboardingPage < PlanData.onboarding.count - 1 {
            withAnimation(Theme.Motion.standard) { onboardingPage += 1 }
        } else {
            go(.signin)
        }
    }

    func acceptPlan() {
        library?.acceptLast()
        Telemetry.log(.planKept)
        withAnimation(Theme.Motion.standard) {
            accepted = true
            planned = true
        }
        persist()
        deferredTask = Task { [weak self] in
            try? await Task.sleep(for: Theme.Motion.acceptSettle)
            guard !Task.isCancelled else { return }
            self?.go(.home)
        }
    }

    func planAround(_ venue: Venue) {
        startPlan(around: venue)
    }

    func tryAnotherPlan() {
        planIndex += 1
        go(.loading)
    }

    var wantsDifferentPlan: Bool { planIndex > 0 }

    private func cancelTimers() {
        deferredTask?.cancel(); deferredTask = nil
    }
}
