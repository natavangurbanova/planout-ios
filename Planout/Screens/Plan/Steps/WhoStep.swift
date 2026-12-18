//
//  WhoStep.swift
//  Planout
//

import SwiftUI

struct WhoStep: View {
    @Environment(AppRouter.self) private var router
    @Environment(LocationStore.self) private var locations

    var body: some View {
        StepFrame(step: .who) {
            StepHeader(
                kicker: router.kicker(for: .who),
                title: "Who's coming?"
            )
            .padding(.top, 30)
            .padding(.bottom, 26)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(CompanyType.allCases) { company in
                    ChoiceTile(
                        icon: company.icon,
                        label: company.label,
                        isSelected: router.draft.company == company,
                        showsCheck: true
                    ) {
                        router.update { $0.choose(company) }
                        if company == .solo || company == .partner {
                            router.advance(from: .who, after: true)
                        }
                    }
                }
            }

            if router.draft.isGroup {
                groupSize
                    .transition(.opacity.combined(with: .offset(y: 6)))
            }

            Spacer(minLength: 16)

            if router.draft.isGroup {
                HintText(text: "Next: how it should feel")
                    .padding(.bottom, 12)
                PrimaryButton(title: "Continue", icon: Icons.arrowRight) {
                    router.advance(from: .who)
                }
            } else {
                if let anchor = router.anchorVenue {
                    InfoNote(icon: Icons.bookmark, text: Text("Planning around \(Text(verbatim: anchor.name).foregroundStyle(.white))"))
                } else if let location = locations.selected {
                    InfoNote(text: Text(verbatim: location.aroundLine))
                }
                HintText(text: "Tap an answer to continue")
                    .padding(.top, 16)
            }
        }
    }

    private var groupSize: some View {
        VStack(alignment: .leading, spacing: 10) {
            SoftCard(padding: EdgeInsets(top: 14, leading: 18, bottom: 14, trailing: 14)) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("How many?")
                            .font(Typo.sans(15, .semibold))
                        Text("Including you")
                            .font(Typo.caption)
                            .foregroundStyle(Color.white.opacity(0.45))
                    }
                    Spacer()
                    HStack(spacing: 4) {
                        stepperButton(Icons.minus, label: "Fewer", enabled: router.draft.groupSize > PlanDraft.groupSizes.lowerBound) {
                            router.update { $0.groupSize -= 1 }
                        }
                        Text(verbatim: "\(router.draft.groupSize)")
                            .font(Typo.serif(26))
                            .monospacedDigit()
                            .frame(minWidth: 34)
                            .contentTransition(.numericText())
                        stepperButton(Icons.plus, label: "More", enabled: router.draft.groupSize < PlanDraft.groupSizes.upperBound, highlighted: true) {
                            router.update { $0.groupSize += 1 }
                        }
                    }
                    .padding(4)
                    .glassSurface(in: .capsule)
                }
            }
        }
        .padding(.top, 16)
    }

    private func stepperButton(
        _ icon: Icon, label: LocalizedStringResource, enabled: Bool, highlighted: Bool = false, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            IconView(icon: icon, size: 15, color: .white, lineWidth: 1.8)
                .frame(width: 40, height: 40)
                .background(highlighted ? Theme.Palette.accent.opacity(0.16) : .clear, in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(LiftButtonStyle(pressedScale: 0.9))
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
        .accessibilityLabel(Text(label))
    }
}
