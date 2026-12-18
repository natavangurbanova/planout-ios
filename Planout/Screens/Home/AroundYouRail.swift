//
//  AroundYouRail.swift
//  Planout
//

import SwiftUI

struct AroundYouRail: View {
    let venues: [Venue]
    let isLoading: Bool
    let placeName: String?
    let showsDistance: Bool
    var onSelect: (Venue) -> Void = { _ in }
    var onSeeAll: (() -> Void)?

    var bleed: CGFloat = Theme.Metric.screenPadH

    var body: some View {
        if isLoading || !venues.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(title)
                        .font(Typo.title4)
                    Spacer()
                    if let onSeeAll {
                        Button(action: onSeeAll) {
                            Text("See all")
                                .font(Typo.footnote)
                                .foregroundStyle(Theme.Palette.accentBright)
                                .frame(minHeight: 32)
                                .contentShape(.rect)
                        }
                        .buttonStyle(LiftButtonStyle())
                    }
                }

                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 12) {
                        if venues.isEmpty {
                            HStack(alignment: .top, spacing: 12) {
                                ForEach(0..<3, id: \.self) { _ in placeholder }
                            }
                            .shimmer()
                        } else {
                            ForEach(venues) { venue in
                                Button { onSelect(venue) } label: { card(venue) }
                                    .buttonStyle(LiftButtonStyle())
                            }
                        }
                    }
                    .padding(.horizontal, bleed)
                    .padding(.bottom, 4)
                }
                .scrollIndicators(.hidden)
                .padding(.horizontal, -bleed)
            }
        }
    }

    private var title: LocalizedStringResource {
        if showsDistance { return "Around you tonight" }
        if let placeName { return "Around \(placeName)" }
        return "Places tonight"
    }

    private func card(_ venue: Venue) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                venue.category.gradient
                RadialGlow(color: venue.category.tint, opacity: 0.55, diameter: 170, falloff: 0.6)
                    .offset(x: -30, y: -20)
                IconView(icon: venue.category.icon, size: 26, color: .white.opacity(0.9), lineWidth: 1.4)
            }
            .frame(width: 150, height: 100)
            .clipShape(.rect(cornerRadius: Theme.R.xl))

            Text(verbatim: venue.name)
                .font(Typo.sans(14, .semibold))
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            Text(verbatim: venue.summary(showingDistance: showsDistance))
                .font(Typo.caption)
                .foregroundStyle(Color.white.opacity(0.45))
                .lineLimit(1)
        }
        .frame(width: 150, alignment: .leading)
    }

    private var placeholder: some View {
        VStack(alignment: .leading, spacing: 8) {
            SkeletonBlock(width: 150, height: 100, radius: Theme.R.xl)
            SkeletonBlock(width: 120, height: 13)
            SkeletonBlock(width: 80, height: 10)
        }
    }
}
