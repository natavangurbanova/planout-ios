//
//  PlanStore.swift
//  Planout
//

import Foundation

@Observable
@MainActor
final class PlanStore {

    private(set) var current: EveningPlan?
    private(set) var isGenerating = false
    private(set) var problem: PlanProblem?
    private(set) var swapMessage: LocalizedStringResource?

    private let generator: PlanGenerator
    private let planner: AIPlanner
    private var seen: [Venue] = []

    private static let defaultsKey = "planout.currentPlan"
    private static let ownerKey = "planout.currentPlanOwner"

    init(venues: VenueServiceProtocol = VenueCatalog.shared) {
        generator = PlanGenerator(venues: venues)
        planner = AIPlanner(venues: venues)
        restore()
    }

    private func restore() {
        guard let data = UserDefaults.standard.data(forKey: Self.defaultsKey),
              let stored = try? JSONDecoder().decode(EveningPlan.self, from: data),
              EveningDay.start(of: stored.steps.first?.suggestedTime ?? stored.createdAt) >= EveningDay.start(of: .now)
        else { return }
        current = stored
    }

    private func planCurrency(at location: PlanLocation) async -> String? {
        if let code = CurrencyPreference.chosen ?? location.currency { return code }
        return await AreaCurrency.code(at: location.coordinate)
    }

    private func persist() {
        guard let current, let data = try? JSONEncoder().encode(current) else {
            UserDefaults.standard.removeObject(forKey: Self.defaultsKey)
            return
        }
        UserDefaults.standard.set(data, forKey: Self.defaultsKey)
    }

    func generate(
        draft: PlanDraft,
        location: PlanLocation?,
        isRetry: Bool,
        anchor: Venue? = nil,
        measuredFromYou: Bool,
        weather: EveningWeather? = nil,
        aiUserID: String? = nil
    ) async -> EveningPlan? {
        guard let location else {
            problem = .noLocation
            return nil
        }

        isGenerating = true
        problem = nil
        defer { isGenerating = false }

        if draft.nightIn {
            return generateStayIn(draft: draft, location: location)
        }

        var brief = PlanBrief(draft: draft)
        if draft.exact == nil, let code = await planCurrency(at: location) {
            brief.currency = code
        }
        seen = isRetry ? seen + (current?.venues ?? []) : []

        if let aiUserID {
            do {
                if let plan = try await planner.plan(
                    brief: brief, location: location, weather: weather, userID: aiUserID,
                    anchor: anchor, avoiding: seen
                ) {
                    return keep(plan, measuredFromYou: measuredFromYou)
                }
            } catch PlannerError.freeLimit {
                problem = .freeLimit
                return nil
            } catch PlannerError.offline {
                problem = .offline
                return nil
            } catch PlannerError.noMatch(let suggestions) {
                problem = .noMatch(fixes(from: suggestions, draft: draft))
                return nil
            } catch PlanGenerator.PlanningError.anchorClosed(let name) {
                problem = .anchorClosed(name)
                return nil
            } catch {}
        }

        do {
            guard let plan = try await generator.plan(
                brief: brief, location: location, weather: weather, anchor: anchor, avoiding: seen
            ) else {
                problem = .noMatch(Self.defaultFixes(for: draft))
                return nil
            }
            return keep(plan, measuredFromYou: measuredFromYou)
        } catch PlanGenerator.PlanningError.anchorClosed(let name) {
            problem = .anchorClosed(name)
            return nil
        } catch {
            problem = .lateNight
            return nil
        }
    }

    private func keep(_ plan: EveningPlan, measuredFromYou: Bool) -> EveningPlan {
        var plan = plan
        plan.measuredFromYou = measuredFromYou
        current = plan
        problem = nil
        persist()
        return plan
    }

    func generateStayIn(draft: PlanDraft, location: PlanLocation) -> EveningPlan {
        var plan = PlanGenerator(venues: MockVenueService()).stayInPlan(
            company: draft.company ?? .partner, mood: draft.plannerMood, budget: .stayIn, location: location
        )
        plan.people = draft.people
        current = plan
        problem = nil
        persist()
        return plan
    }

    func adopt(_ plan: EveningPlan) {
        current = plan
        seen = []
        problem = nil
        persist()
    }

    func clearProblem() {
        problem = nil
    }

    private func fixes(from suggestions: [PlannerSuggestion], draft: PlanDraft) -> [PlanFix] {
        let mapped = suggestions.compactMap { suggestion -> PlanFix? in
            switch suggestion.kind {
            case "raiseBudget":
                return PlanFix(action: .raiseBudget(suggestion.value.map { Int($0.rounded()) }), label: suggestion.label)
            case "widenRange":
                return (draft.range ?? .ride).wider.map { PlanFix(action: .widenRange($0), label: suggestion.label) }
            case "fewerStops":
                return PlanFix(action: .fewerStops, label: suggestion.label)
            case "nightIn":
                return PlanFix(action: .nightIn, label: suggestion.label)
            default:
                return nil
            }
        }
        var unique: [PlanFix] = []
        for fix in mapped where !unique.contains(where: { $0.id == fix.id }) { unique.append(fix) }
        if !unique.contains(where: { $0.action == .nightIn }) { unique.append(PlanFix(action: .nightIn)) }
        return Array(unique.prefix(3))
    }

    static func defaultFixes(for draft: PlanDraft) -> [PlanFix] {
        var fixes: [PlanFix] = []
        if draft.exact != nil || (draft.spend?.weight ?? 0) < SpendLevel.treat.weight {
            fixes.append(PlanFix(action: .raiseBudget(nil)))
        }
        if let wider = (draft.range ?? .ride).wider {
            fixes.append(PlanFix(action: .widenRange(wider)))
        }
        fixes.append(PlanFix(action: .nightIn))
        return fixes
    }

    func setOwner(_ ownerID: String?) {
        let stored = UserDefaults.standard.string(forKey: Self.ownerKey)
        guard stored != ownerID else { return }

        clear()
        if let ownerID {
            UserDefaults.standard.set(ownerID, forKey: Self.ownerKey)
        } else {
            UserDefaults.standard.removeObject(forKey: Self.ownerKey)
        }
    }

    func alternatives(for step: PlanStep, location: PlanLocation?) async -> [Venue] {
        guard let plan = current, let location, let venue = step.venue else { return [] }
        let index = plan.steps.firstIndex { $0.id == step.id } ?? 0
        let neighbour = index > 0
            ? plan.steps[index - 1].venue?.coordinate
            : plan.steps.dropFirst().first?.venue?.coordinate

        swapMessage = nil
        let found = await generator.alternatives(
            to: step, venue: venue, near: neighbour ?? location.coordinate,
            brief: PlanBrief(plan: plan), excluding: plan.venues
        )
        if found.isEmpty {
            swapMessage = "We couldn't find another place nearby that's usually open then."
        }
        return found
    }

    func neighbour(of step: PlanStep) -> Venue? {
        guard let plan = current, let index = plan.steps.firstIndex(where: { $0.id == step.id }) else { return nil }
        return index > 0 ? plan.steps[index - 1].venue : plan.steps.dropFirst().first?.venue
    }

    func replace(_ step: PlanStep, with replacement: Venue, location: PlanLocation?) {
        guard let plan = current, let location else { return }

        let measured = replacement.measured(from: location.coordinate)
        var steps = plan.steps.map { existing in
            existing.id == step.id
                ? PlanStep(
                    id: measured.id, kind: existing.kind, title: measured.name,
                    detail: measured.address,
                    hopDetail: nil,
                    suggestion: String(localized: (existing.role ?? .dinner).reason(company: plan.company, mood: plan.mood)),
                    venue: measured, suggestedTime: existing.suggestedTime,
                    activity: existing.activity,
                    timeZoneID: existing.timeZoneID,
                    role: existing.role,
                    backup: existing.backup?.id == replacement.id ? existing.venue : existing.backup
                )
                : existing
        }

        for index in steps.indices {
            steps[index].hopDetail = index > 0
                ? PlanGenerator.hop(to: steps[index].venue ?? measured, from: steps[index - 1].venue)
                : nil
        }

        current = EveningPlan(
            id: plan.id, title: plan.title, company: plan.company, mood: plan.mood,
            budget: plan.budget, range: plan.range, locationName: plan.locationName,
            steps: steps, createdAt: plan.createdAt, measuredFromYou: plan.measuredFromYou,
            summary: plan.summary,
            totalEstimate: step.estimatedCost == nil ? plan.totalEstimate : nil,
            currency: plan.currency, fitsBudget: plan.fitsBudget,
            budgetLimit: plan.budgetLimit, people: plan.people, comparedCount: plan.comparedCount
        )
        persist()
    }

    func clear() {
        current = nil
        seen = []
        problem = nil
        persist()
    }
}
