//
//  MoodStep.swift
//  Planout
//

import SwiftUI

struct MoodStep: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        StepFrame(step: .mood, canSkip: true) {
            StepHeader(
                kicker: router.kicker(for: .mood),
                title: "How should it feel?"
            )
            .padding(.top, 30)
            .padding(.bottom, 26)

            let moods = MoodType.choices(for: router.draft.company)
            Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                ForEach(Array(stride(from: 0, to: moods.count, by: 2)), id: \.self) { index in
                    GridRow {
                        if index + 1 < moods.count {
                            tile(for: moods[index])
                            tile(for: moods[index + 1])
                        } else {
                            tile(for: moods[index]).gridCellColumns(2)
                        }
                    }
                }
            }

            Spacer(minLength: 16)

            HintText(text: "Tap one to continue")
        }
    }

    private func tile(for mood: MoodType) -> some View {
        ChoiceTile(
            icon: mood.icon,
            label: mood.label,
            detail: mood.detail,
            isSelected: router.draft.mood == mood,
            height: 98
        ) {
            router.update { $0.choose(mood) }
            router.advance(from: .mood, after: true)
        }
    }
}
