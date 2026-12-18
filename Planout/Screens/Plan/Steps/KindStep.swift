//
//  KindStep.swift
//  Planout
//

import SwiftUI

struct KindStep: View {
    @Environment(AppRouter.self) private var router
    @State private var planFullEvening = false

    private var isLate: Bool {
        PlanGenerator.isLateNight(router.draft.start(), calendar: .current)
    }

    var body: some View {
        if isLate && !planFullEvening {
            LateKindStep { planFullEvening = true }
        } else {
            regular
        }
    }

    private var regular: some View {
        StepFrame(step: .kind, canSkip: true) {
            StepHeader(kicker: router.kicker(for: .kind), title: "What sounds good?")
                .padding(.top, 22)
                .padding(.bottom, 18)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                        ForEach(EveningKind.allCases) { kind in
                            KindCard(kind: kind, isSelected: router.draft.kinds.contains(kind)) {
                                router.update { $0.toggle(kind) }
                            }
                        }
                    }

                    Button { router.go(.ownWords) } label: {
                        HStack(spacing: 8) {
                            IconView(icon: Icons.pencil, size: 15, color: Theme.Palette.accent, lineWidth: 1.6)
                            if router.draft.ownWords.isEmpty {
                                Text("Something else…")
                            } else {
                                Text(verbatim: "“\(router.draft.ownWords)”")
                                    .lineLimit(1)
                            }
                        }
                        .font(Typo.sans(14, .semibold))
                        .foregroundStyle(Color.white.opacity(0.85))
                        .padding(.horizontal, 16)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(Color.white.opacity(router.draft.ownWords.isEmpty ? 0.02 : 0.06), in: .rect(cornerRadius: 22))
                        .overlay {
                            RoundedRectangle(cornerRadius: 22)
                                .stroke(
                                    router.draft.ownWords.isEmpty ? Color.white.opacity(0.2) : Theme.Palette.accent,
                                    style: StrokeStyle(lineWidth: 1, dash: router.draft.ownWords.isEmpty ? [4, 4] : [])
                                )
                        }
                        .contentShape(.rect(cornerRadius: 22))
                    }
                    .buttonStyle(LiftButtonStyle())
                    .padding(.top, 10)

                    FlowLayout(spacing: 8) {
                        ForEach(Vibe.allCases) { vibe in
                            VibeChip(label: Text(vibe.label), isSelected: router.draft.vibes.contains(vibe)) {
                                router.update { $0.toggle(vibe) }
                            }
                        }
                    }
                    .padding(.top, 18)
                }
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)

            preview
                .padding(.top, 12)

            PrimaryButton(title: "Continue", icon: Icons.arrowRight) {
                router.advance(from: .kind)
            }
            .padding(.top, 12)
        }
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("How many stops?")
                    .font(Typo.sans(15, .semibold))
                Spacer()
                Text("Change them later too")
                    .font(Typo.caption)
                    .foregroundStyle(Color.white.opacity(0.45))
            }
            LengthPicker(selection: router.draft.eveningLength) { length in
                router.update { $0.choose(length) }
            }
            OutlineStrip(outline: router.outline)
        }
        .padding(12)
        .background(Theme.Grad.summary, in: .rect(cornerRadius: Theme.R.card))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.R.card).stroke(Theme.Palette.accent.opacity(0.28), lineWidth: 1)
        }
    }
}

private struct KindCard: View {
    let kind: EveningKind
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                IconView(icon: kind.icon, size: 22, color: isSelected ? .white : Theme.Palette.accentBright, lineWidth: 1.5)
                    .frame(width: 42, height: 42)
                    .background {
                        Circle().fill(
                            isSelected
                                ? AnyShapeStyle(RadialGradient(
                                    colors: [Theme.Palette.accentBright, Theme.Palette.clay, Theme.Palette.plum],
                                    center: .init(x: 0.35, y: 0.3), startRadius: 0, endRadius: 30
                                ))
                                : AnyShapeStyle(RadialGradient(
                                    colors: [Theme.Palette.accentBright.opacity(0.22), Theme.Palette.plum.opacity(0.12)],
                                    center: .init(x: 0.35, y: 0.3), startRadius: 0, endRadius: 30
                                ))
                        )
                    }
                    .shadow(color: Theme.Palette.accentBright.opacity(isSelected ? 0.45 : 0), radius: 11)
                Text(kind.label)
                    .font(Typo.sans(14, .semibold))
                    .foregroundStyle(isSelected ? .white : Color.white.opacity(0.85))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 94)
            .selectable(isSelected, radius: 22)
            .contentShape(.rect(cornerRadius: 22))
        }
        .buttonStyle(LiftButtonStyle())
        .animation(Theme.Motion.standard, value: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct LateKindStep: View {
    @Environment(AppRouter.self) private var router
    let onFullEvening: () -> Void

    var body: some View {
        StepFrame(step: .kind, canSkip: true) {
            InfoNote(
                icon: Icons.moon,
                tint: Theme.Palette.lilac,
                fill: Theme.Palette.lilac.opacity(0.10),
                stroke: Theme.Palette.lilac.opacity(0.25),
                text: Text("It's \(Date.now.formatted(date: .omitted, time: .shortened)). Bars and late kitchens are still open — or plan tomorrow.")
            )
            .padding(.top, 22)

            StepHeader(
                kicker: router.kicker(for: .kind),
                title: "Late one — what sounds right?",
                kickerColor: Theme.Palette.lilac
            )
            .padding(.top, 22)
            .padding(.bottom, 26)

            VStack(spacing: 10) {
                OptionRow(
                    icon: Icons.wine,
                    title: "One last stop",
                    detail: "A late bar, lounge or bite nearby",
                    isSelected: router.draft.isLastStop,
                    iconTint: Theme.Palette.accentBright,
                    action: { router.update { $0.chooseLastStop() } }
                ) {
                    CheckDot(isOn: router.draft.isLastStop)
                }
                OptionRow(
                    icon: Icons.couch,
                    title: "A night in",
                    detail: "Ideas for home — a film, tea, a short walk",
                    isSelected: router.draft.nightIn,
                    iconTint: Theme.Palette.lilac,
                    action: { router.update { $0.chooseNightIn() } }
                ) {
                    CheckDot(isOn: router.draft.nightIn)
                }
                OptionRow(
                    icon: Icons.sunset,
                    title: "Plan tomorrow evening",
                    detail: "A full evening, from 19:00 tomorrow",
                    isSelected: false,
                    iconTint: Theme.Palette.accentBright,
                    action: { router.update { $0.moveToTomorrowEvening() } }
                ) {
                    IconView(icon: Icons.chevronRight, size: 12, color: Color.white.opacity(0.35), lineWidth: 1.8)
                }
            }

            Button(action: onFullEvening) {
                Text("Plan a full evening anyway\(Text(" · few places still open").foregroundStyle(Color.white.opacity(0.45)))")
                    .font(Typo.subhead)
                    .foregroundStyle(Color.white.opacity(0.7))
                    .padding(.vertical, 12)
                    .padding(.horizontal, 4)
                    .contentShape(.rect)
            }
            .buttonStyle(LiftButtonStyle())
            .padding(.top, 14)

            Spacer(minLength: 16)

            PrimaryButton(title: "Continue", icon: Icons.arrowRight) {
                router.advance(from: .kind)
            }
        }
    }
}
