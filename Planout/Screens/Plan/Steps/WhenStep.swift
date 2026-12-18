//
//  WhenStep.swift
//  Planout
//

import SwiftUI

struct WhenStep: View {
    @Environment(AppRouter.self) private var router
    @State private var isChoosingTime = false

    private var chosen: PlanDraft.Day? {
        router.draft.hasChosenDay ? router.draft.day : nil
    }

    var body: some View {
        StepFrame(step: .when) {
            StepHeader(kicker: router.kicker(for: .when), title: "When's the evening?")
                .padding(.top, 30)
                .padding(.bottom, 26)

            VStack(spacing: 10) {
                OptionRow(
                    icon: Icons.moon,
                    title: "Tonight",
                    detail: "\(PlanDraft.tonightLine())",
                    isSelected: chosen == .tonight,
                    action: {
                        router.update { $0.planTonight() }
                        router.advance(from: .when, after: true)
                    }
                ) {
                    CheckDot(isOn: chosen == .tonight)
                }
                OptionRow(
                    icon: Icons.sunset,
                    title: "Tomorrow evening",
                    detail: "\(PlanDraft.tomorrowLine())",
                    isSelected: chosen == .tomorrow,
                    action: {
                        router.update { $0.planTomorrow() }
                        router.advance(from: .when, after: true)
                    }
                ) {
                    CheckDot(isOn: chosen == .tomorrow)
                }
                OptionRow(
                    icon: Icons.clock,
                    title: "Another day or time",
                    detail: chosen == .other ? "\(router.draft.timeLine)" : "Pick a date, a start time and an end",
                    isSelected: chosen == .other,
                    action: { isChoosingTime = true }
                ) {
                    IconView(icon: Icons.chevronRight, size: 12, color: Color.white.opacity(0.4), lineWidth: 1.8)
                }
            }

            Spacer(minLength: 16)

            HintText(text: "Tap one to continue")
        }
        .sheet(isPresented: $isChoosingTime) {
            EveningTimeSheet(draft: router.draft) { router.advance(from: .when, after: true) }
        }
    }
}
