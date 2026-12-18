//
//  SharedPlanSheet.swift
//  Planout
//

import SwiftUI

struct SharedPlanSheet: View {
    @Environment(\.dismiss) private var dismiss
    let plan: EveningPlan
    let onUse: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 10) {
                KickerText(text: "Shared with you")
                Text(verbatim: plan.title)
                    .font(Typo.serif(30))
                    .tracking(-0.5)
                    .prettyWrap()
                if let summary = plan.summary {
                    Text(verbatim: summary)
                        .font(Typo.callout)
                        .foregroundStyle(Color.white.opacity(0.7))
                        .lineSpacing(3)
                        .prettyWrap()
                }
                Text(plan.kicker)
                    .font(Typo.sans(13, .semibold))
                    .foregroundStyle(Theme.Ink.tertiary)
            }
            .padding(.top, 14)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(plan.steps) { step in
                        stop(step)
                    }
                }
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)

            VStack(spacing: 4) {
                if plan.isUpcoming {
                    PrimaryButton(title: "Keep this plan", icon: Icons.check) {
                        dismiss()
                        onUse()
                    }
                } else {
                    HintText(text: "This evening has already passed.")
                        .padding(.bottom, 8)
                }
                LinkText(title: "Not now") { dismiss() }
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 8)
        .presentationDetents([.medium, .large])
        .planSheet()
    }

    private func stop(_ step: PlanStep) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Text(verbatim: step.timeText)
                .font(Typo.sans(14, .semibold))
                .monospacedDigit()
                .foregroundStyle(Theme.Palette.accentBright)
                .frame(width: 64, alignment: .leading)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: step.title)
                    .font(Typo.sans(16, .semibold))
                if let line = step.why ?? step.detail {
                    Text(verbatim: line)
                        .font(Typo.sans(13.5))
                        .foregroundStyle(Color.white.opacity(0.65))
                        .lineSpacing(2)
                        .prettyWrap()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
