//
//  OwnWordsStep.swift
//  Planout
//

import SwiftUI

struct OwnWordsStep: View {
    @Environment(AppRouter.self) private var router
    @State private var text = ""
    @FocusState private var focused: Bool

    private let ideas: [LocalizedStringResource] = ["By the water", "Somewhere new", "Games night"]

    var body: some View {
        StepFrame(step: .ownWords) {
            StepHeader(kicker: router.kicker(for: .kind), title: "In your own words")
                .padding(.top, 26)
                .padding(.bottom, 22)

            PlanTextBox(text: $text, prompt: "Describe your evening…", font: Typo.serif(22), lines: 5, focused: $focused)
                .padding(20)
                .background(Theme.Grad.summary, in: .rect(cornerRadius: Theme.R.card))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.R.card)
                    .stroke(Theme.Palette.accent.opacity(0.55), lineWidth: 1.5)
            }
            .background {
                RoundedRectangle(cornerRadius: Theme.R.card + 5)
                    .fill(Theme.Palette.accent.opacity(0.08))
                    .padding(-5)
            }

            FlowLayout(spacing: 8) {
                ForEach(ideas.indices, id: \.self) { index in
                    VibeChip(label: Text(ideas[index]), icon: Icons.plus, isSelected: false) {
                        text = PlanDraft.appending(String(localized: ideas[index]), to: text, separator: ", ", lowercased: true)
                    }
                }
            }
            .padding(.top, 14)

            Spacer(minLength: 16)

            PrimaryButton(title: "Continue", icon: Icons.arrowRight) {
                router.update { $0.ownWords = text.trimmingCharacters(in: .whitespacesAndNewlines) }
                router.advance(from: .ownWords)
            }
        }
        .dismissesKeyboard { focused = false }
        .onAppear { text = router.draft.ownWords }
        .task {
            try? await Task.sleep(for: .milliseconds(450))
            focused = true
        }
    }
}
