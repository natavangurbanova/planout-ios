//
//  SpendStep.swift
//  Planout
//

import SwiftUI

struct SpendStep: View {
    @Environment(AppRouter.self) private var router
    @State private var isSettingAmount = false

    var body: some View {
        StepFrame(step: .spend, canSkip: true) {
            StepHeader(kicker: router.kicker(for: .spend), title: "Keep it easy, or treat yourselves?")
                .padding(.top, 30)
                .padding(.bottom, 26)

            VStack(spacing: 10) {
                ForEach(SpendLevel.allCases) { level in
                    OptionRow(
                        icon: level.icon,
                        title: level.label,
                        detail: level.note,
                        isSelected: router.draft.exact == nil && router.draft.spend == level,
                        action: {
                            router.update { $0.choose(level) }
                            router.advance(from: .spend, after: true)
                        }
                    ) {
                        HStack(spacing: 4) {
                            ForEach(1...3, id: \.self) { dot in
                                Circle()
                                    .fill(dot <= level.weight ? Theme.Palette.accent : Color.white.opacity(0.16))
                                    .frame(width: 6, height: 6)
                            }
                        }
                    }
                }
            }

            Spacer(minLength: 16)

            Button { isSettingAmount = true } label: {
                Group {
                    if let exact = router.draft.exact {
                        Text("\(BudgetText.exact(exact))\(Text(" · Change").foregroundStyle(Color.white.opacity(0.6)))")
                    } else {
                        Text("Have an exact amount in mind?")
                    }
                }
                .font(Typo.subhead)
                .foregroundStyle(Theme.Palette.accentBright)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .contentShape(.rect)
            }
            .buttonStyle(LiftButtonStyle())

            HintText(text: "Tap one to continue")
                .padding(.top, 2)
        }
        .sheet(isPresented: $isSettingAmount) {
            ExactAmountSheet { amount in
                router.update { $0.choose(amount) }
                isSettingAmount = false
                router.advance(from: .spend, after: true)
            }
        }
    }
}
