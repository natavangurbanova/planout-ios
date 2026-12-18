//
//  PlaceAbout.swift
//  Planout
//

import SwiftUI

struct PlaceAbout: View {
    let venue: Venue
    let fallback: String

    @Environment(PlaceDescriptionStore.self) private var descriptions

    var body: some View {
        let state = descriptions.state(for: venue)
        Group {
            switch state {
            case .ready(let description):
                VStack(alignment: .leading, spacing: 8) {
                    paragraph(description.text)
                    if let source = description.source, let host = description.sourceHost {
                        Link(destination: source) {
                            HStack(spacing: 5) {
                                Text("From \(host)")
                                IconView(icon: Icons.arrowRight, size: 10, color: Theme.Ink.quaternary, lineWidth: 1.7)
                            }
                            .font(Typo.caption)
                            .foregroundStyle(Theme.Ink.quaternary)
                            .contentShape(.rect)
                        }
                        .buttonStyle(LiftButtonStyle())
                    }
                }
            case .loading, nil:
                LoadingLines()
            case .unavailable:
                if !fallback.isEmpty { paragraph(fallback) }
            }
        }
        .transition(.opacity)
        .animation(Theme.Motion.standard, value: state)
        .task(id: venue.id) { descriptions.load(venue) }
    }

    private func paragraph(_ text: String) -> some View {
        Text(verbatim: text)
            .font(Typo.footnote)
            .foregroundStyle(Color.white.opacity(0.72))
            .lineSpacing(3)
            .prettyWrap()
    }
}

private struct LoadingLines: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulsing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach([1.0, 0.92, 0.6], id: \.self) { fraction in
                GeometryReader { geo in
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                        .frame(width: geo.size.width * fraction)
                }
                .frame(height: 9)
            }
        }
        .padding(.vertical, 3)
        .opacity(pulsing ? 0.45 : 1)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: pulsing)
        .onAppear { pulsing = true }
        .accessibilityLabel("Loading a description of this place")
    }
}
