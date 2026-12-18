//
//  TonightCard.swift
//  Planout
//

import SwiftUI

struct TonightCard: View {
    @Environment(AppRouter.self) private var router
    let plan: EveningPlan
    let calendar: CalendarExportModel

    var body: some View {
        HeroCard {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    KickerText(text: "\(plan.dayLabel)", color: Color.white.opacity(0.72))
                    Spacer()
                    if let window = plan.timeWindow {
                        InfoPill(icon: Icons.clock, text: window)
                    }
                }

                Text(verbatim: plan.title)
                    .font(Typo.serif(36))
                    .tracking(Typo.Track.hero)
                    .lineSpacing(-4)
                    .prettyWrap()

                VStack(spacing: 11) {
                    ForEach(plan.steps) { step in
                        HStack(spacing: 12) {
                            IconTile(icon: step.role?.icon ?? step.activity.icon)
                            Text(verbatim: step.title)
                                .font(Typo.subhead)
                                .foregroundStyle(Color.white.opacity(0.9))
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(verbatim: step.timeText)
                                .font(Typo.caption)
                                .monospacedDigit()
                                .foregroundStyle(Color.white.opacity(0.6))
                        }
                    }
                }
                .padding(.top, 2)

                OnCardButton(title: "See the full plan", icon: Icons.arrowRight) {
                    router.openKeptPlan()
                }
                .padding(.top, 6)

                PlainTextButton(
                    title: calendar.isAdded(plan) ? "In your calendar ✓" : "Add to Calendar",
                    font: Typo.footnote,
                    color: Color.white.opacity(0.75),
                    height: 32
                ) {
                    Task { await calendar.add(plan) }
                }
                .disabled(calendar.isAdding || calendar.isAdded(plan))
                .frame(maxWidth: .infinity)
            }
        }
    }
}
