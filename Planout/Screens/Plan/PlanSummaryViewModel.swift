//
//  PlanSummaryViewModel.swift
//  Planout
//

import Foundation

@Observable
@MainActor
final class PlanSummaryViewModel {
    var isChoosingLocation = false
    var isChoosingTime = false
    var isAskingConsent = false
    var areaChanged = false
    var editingStop: StopTimeChoice?

    private static let areaNoticeDuration: Duration = .seconds(2.5)

    func isOutOfFreePlans(library: PlanLibrary, entitlements: EntitlementStore) -> Bool {
        entitlements.status == .free && library.remainingFreePlans() == 0
    }

    func areaLine(for draft: PlanDraft, location: PlanLocation?) -> String {
        let start = draft.start().formatted(date: .omitted, time: .shortened)
        return draft.nightIn
            ? String(localized: "At home · from \(start)")
            : location?.aroundLine ?? String(localized: "Around you")
    }

    func editTime(at index: Int, in outline: EveningBlueprint) {
        guard let range = outline.timeRange(at: index) else {
            isChoosingTime = true
            return
        }
        editingStop = StopTimeChoice(slot: outline.slots[index], range: range)
    }

    func plan(router: AppRouter, isOutOfFreePlans: Bool) {
        if !isOutOfFreePlans, PlannerConfig.isConfigured, AIConsent.current == .undecided {
            isAskingConsent = true
        } else {
            router.go(.loading)
        }
    }

    func decideConsent(_ decision: AIConsent, router: AppRouter) {
        AIConsent.current = decision
        router.go(.loading)
    }

    func locationChanged(from old: PlanLocation?, to new: PlanLocation?) -> Bool {
        old != nil && old != new
    }

    func waitForAreaNotice() async {
        try? await Task.sleep(for: Self.areaNoticeDuration)
    }
}
