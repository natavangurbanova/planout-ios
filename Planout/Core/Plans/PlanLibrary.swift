//
//  PlanLibrary.swift
//  Planout
//

import Foundation
import SwiftData

@Observable
@MainActor
final class PlanLibrary {

    #if DEBUG
    static let freeLimit = Int.max
    #else
    static let freeLimit = 3
    #endif

    private(set) var ownerID: String?
    private var context: ModelContext?

    func attach(_ context: ModelContext) {
        self.context = context
        pruneAbandoned()
    }

    func setOwner(_ id: String?) {
        ownerID = id
    }

    private(set) var lastRecordID: UUID?

    @discardableResult
    func recordGeneration(of plan: EveningPlan, at now: Date = .now) -> UUID? {
        guard let context, let ownerID else { return nil }

        let saved = SavedPlan(
            ownerID: ownerID,
            title: plan.title,
            activity: plan.activity,
            company: plan.company,
            mood: plan.mood,
            budget: plan.budget,
            createdAt: now
        )
        context.insert(saved)
        try? context.save()
        lastRecordID = saved.id
        return saved.id
    }

    func forgetLast() {
        lastRecordID = nil
    }

    func acceptLast(at now: Date = .now) {
        accept(lastRecordID, at: now)
    }

    func accept(_ id: UUID?, at now: Date = .now) {
        guard let context, let id else { return }

        var descriptor = FetchDescriptor<SavedPlan>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        guard let plan = try? context.fetch(descriptor).first else { return }

        let owner = plan.ownerID
        let evening = EveningDay.start(of: now)
        let kept = FetchDescriptor<SavedPlan>(
            predicate: #Predicate { $0.ownerID == owner && $0.acceptedAt != nil }
        )
        for other in (try? context.fetch(kept)) ?? [] where other.id != id {
            if let date = other.acceptedAt, EveningDay.start(of: date) == evening {
                other.acceptedAt = nil
            }
        }

        plan.acceptedAt = now
        try? context.save()
    }

    func removeFromHistory(_ plan: SavedPlan) {
        plan.acceptedAt = nil
        try? context?.save()
    }

    func keptTitleTonight(now: Date = .now) -> String? {
        guard let context, let ownerID else { return nil }
        let descriptor = FetchDescriptor<SavedPlan>(
            predicate: #Predicate { $0.ownerID == ownerID && $0.acceptedAt != nil }
        )
        let evening = EveningDay.start(of: now)
        return ((try? context.fetch(descriptor)) ?? [])
            .first { $0.acceptedAt.map { EveningDay.start(of: $0) == evening } ?? false }?
            .title
    }

    func keptEveningsCount() -> Int {
        guard let context, let ownerID else { return 0 }
        let descriptor = FetchDescriptor<SavedPlan>(
            predicate: #Predicate { $0.ownerID == ownerID && $0.acceptedAt != nil }
        )
        return (try? context.fetchCount(descriptor)) ?? 0
    }

    func remainingFreePlans() -> Int {
        guard let context, let ownerID else { return Self.freeLimit }

        let descriptor = FetchDescriptor<SavedPlan>(predicate: #Predicate { $0.ownerID == ownerID })
        let used = (try? context.fetchCount(descriptor)) ?? 0
        return max(0, Self.freeLimit - used)
    }

    func deleteAll(ownerID: String) {
        guard let context else { return }
        try? context.delete(model: SavedPlan.self, where: #Predicate { $0.ownerID == ownerID })
        try? context.save()
    }

    private func pruneAbandoned(now: Date = .now) {
        guard let context,
              let cutoff = Calendar.current.date(byAdding: .day, value: -14, to: now)
        else { return }

        try? context.delete(
            model: SavedPlan.self,
            where: #Predicate { $0.acceptedAt == nil && $0.createdAt < cutoff }
        )
        try? context.save()
    }
}
