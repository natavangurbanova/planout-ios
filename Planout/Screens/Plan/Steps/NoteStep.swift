//
//  NoteStep.swift
//  Planout
//

import SwiftUI

struct NoteStep: View {
    @Environment(AppRouter.self) private var router
    @State private var text = ""
    @FocusState private var focused: Bool

    private let ideas: [LocalizedStringResource] = ["It's our anniversary", "No loud places", "Ends by 11pm"]

    var body: some View {
        StepFrame(step: .note) {
            StepHeader(
                kicker: "Optional",
                title: "Anything else we should know?",
                subtitle: "Say it the way you'd tell a friend."
            )
            .padding(.top, 30)
            .padding(.bottom, 22)

            PlanTextBox(
                text: $text,
                prompt: "Tell us anything — “it's our anniversary”, “no loud places”, “ends by 11pm”",
                font: Typo.sans(15.5),
                lines: 4,
                focused: $focused
            )
            .padding(16)
            .background(Color.white.opacity(0.045), in: .rect(cornerRadius: Theme.R.xl))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.R.xl)
                    .stroke(focused ? Theme.Palette.accent.opacity(0.55) : Color.white.opacity(0.12), lineWidth: 1)
            }

            FlowLayout(spacing: 8) {
                ForEach(ideas.indices, id: \.self) { index in
                    VibeChip(label: Text(ideas[index]), icon: Icons.plus, isSelected: false) {
                        text = PlanDraft.appending(String(localized: ideas[index]), to: text, separator: ". ", lowercased: false)
                    }
                }
            }
            .padding(.top, 14)

            Spacer(minLength: 16)

            PrimaryButton(title: "Save") {
                router.update { $0.note = text.trimmingCharacters(in: .whitespacesAndNewlines) }
                router.reviewPlan()
            }
            LinkText(title: "Skip") {
                router.update { $0.note = "" }
                router.reviewPlan()
            }
            .padding(.top, 6)
        }
        .dismissesKeyboard { focused = false }
        .onAppear { text = router.draft.note }
    }
}
