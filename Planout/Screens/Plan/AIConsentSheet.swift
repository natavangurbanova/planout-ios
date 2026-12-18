//
//  AIConsentSheet.swift
//  Planout
//

import SwiftUI

extension View {
    func aiConsentSheet(
        isPresented: Binding<Bool>, onDecision: @escaping (AIConsent) -> Void
    ) -> some View {
        sheet(isPresented: isPresented) {
            AIConsentSheet(onDecision: onDecision)
        }
    }
}

private struct AIConsentSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onDecision: (AIConsent) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                KickerText(text: "Once, before your first plan")
                Text("Before we plan together")
                    .font(Typo.title2)
                    .tracking(Typo.Track.title)
            }
            .padding(.top, 10)

            VStack(alignment: .leading, spacing: 16) {
                row(Icons.share, "What we send", "Your answers and anything you type, the area you chose, and the names of nearby places we found.")
                row(Icons.sparkle, "Where it goes", "It's sent to OpenAI, which helps us choose the stops and write why each one fits. It isn't used to train their models.")
                row(Icons.shield, "What stays with you", "Your name and email are never sent. Your account ID only goes to our server, to count your plans.")
            }
            .padding(.top, 4)

            if let privacy = URL(string: Legal.privacyURL) {
                Link(destination: privacy) {
                HStack(spacing: 4) {
                    Text("Read the Privacy Policy")
                    IconView(icon: Icons.arrowRight, size: 12, color: Theme.Palette.accentBright, lineWidth: 1.7)
                }
                .font(Typo.sans(14, .semibold))
                .foregroundStyle(Theme.Palette.accentBright)
                }
            }

            VStack(spacing: 4) {
                PrimaryButton(title: "Continue") {
                    onDecision(.granted)
                    dismiss()
                }
                LinkText(title: "Plan without AI") {
                    onDecision(.declined)
                    dismiss()
                }
            }
            .padding(.top, 4)
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .presentationDetents([.height(560)])
        .interactiveDismissDisabled()
        .planSheet()
    }

    private func row(_ icon: Icon, _ title: LocalizedStringResource, _ detail: LocalizedStringResource) -> some View {
        HStack(alignment: .top, spacing: 14) {
            IconView(icon: icon, size: 19, color: Theme.Palette.accent, lineWidth: 1.5)
                .frame(width: 40, height: 40)
                .background(Theme.Palette.accent.opacity(0.13), in: .rect(cornerRadius: Theme.R.chip))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(Typo.sans(15, .semibold))
                Text(detail)
                    .font(Typo.sans(13.5))
                    .foregroundStyle(Color.white.opacity(0.7))
                    .lineSpacing(2)
                    .prettyWrap()
            }
        }
    }
}
