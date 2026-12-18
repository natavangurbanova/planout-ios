//
//  PlanShareCard.swift
//  Planout
//

import SwiftUI

struct PlanShareCard: View {
    let plan: EveningPlan

    static let size = CGSize(width: 360, height: 450)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                PlanoutMark()
                    .frame(width: 22, height: 22)
                Text(verbatim: "PLANOUT")
                    .font(Typo.serif(13))
                    .tracking(3)
                    .foregroundStyle(Color.white.opacity(0.85))
                Spacer()
                if let window = plan.timeWindow {
                    InfoPill(icon: Icons.clock, text: window)
                }
            }

            KickerText(text: plan.kicker, color: Color.white.opacity(0.72))
                .padding(.top, 26)

            Text(verbatim: plan.title)
                .font(Typo.serif(30))
                .tracking(Typo.Track.hero)
                .lineSpacing(-3)
                .lineLimit(3)
                .minimumScaleFactor(0.8)
                .padding(.top, 8)

            VStack(alignment: .leading, spacing: 12) {
                ForEach(plan.steps.prefix(4)) { step in
                    HStack(spacing: 12) {
                        IconTile(icon: step.role?.icon ?? step.activity.icon)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: step.title)
                                .font(Typo.sans(15, .semibold))
                                .lineLimit(1)
                            Text(step.role?.label ?? step.activity.shortLabel)
                                .font(Typo.caption)
                                .foregroundStyle(Color.white.opacity(0.6))
                        }
                        Spacer(minLength: 8)
                        Text(verbatim: step.timeText)
                            .font(Typo.sans(13, .semibold))
                            .monospacedDigit()
                            .foregroundStyle(Theme.Palette.accentBright)
                    }
                }
            }
            .padding(.top, 22)

            Spacer(minLength: 16)

            HStack {
                Text(verbatim: plan.locationName)
                    .lineLimit(1)
                Spacer()
                Text("Planned with Planout")
            }
            .font(Typo.caption)
            .foregroundStyle(Color.white.opacity(0.55))
        }
        .foregroundStyle(.white)
        .padding(26)
        .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
        .background(alignment: .topTrailing) {
            RadialGlow(color: .white, opacity: 0.22, diameter: 300, falloff: 0.66)
                .offset(x: 90, y: -150)
        }
        .background(DiagonalHatch(angle: .degrees(135), spacing: 9, color: Color.white.opacity(0.035)))
        .background(Theme.Grad.tonight)
        .environment(\.colorScheme, .dark)
    }
}
