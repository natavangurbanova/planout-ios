//
//  ExploreComponents.swift
//  Planout
//

import SwiftUI

struct ExploreSection<Content: View>: View {
    let title: LocalizedStringResource
    var tint: Color = Theme.Ink.quaternary
    var icon: Icon? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                if let icon {
                    IconView(icon: icon, size: 13, color: tint, lineWidth: 1.6)
                }
                KickerText(text: title, color: tint)
            }

            ScrollView(.horizontal) {
                content
                    .scrollTargetLayout()
                    .padding(.bottom, 4)
            }
            .contentMargins(.horizontal, Theme.Metric.screenPadH, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
            .padding(.horizontal, -Theme.Metric.screenPadH)
        }
    }
}

struct VenueRow: View {
    let venue: Venue
    let showsDistance: Bool

    var body: some View {
        HStack(spacing: 13) {
            IconTile(
                icon: venue.category.icon,
                background: venue.category.tint.opacity(0.18),
                tint: venue.category.tint,
                lineWidth: 1.5
            )

            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: venue.name)
                    .font(Typo.sans(15, .semibold))
                    .tracking(Typo.Track.body)
                    .lineLimit(1)
                Text(verbatim: venue.summary(showingDistance: showsDistance))
                    .font(Typo.caption)
                    .foregroundStyle(venue.category.tint.opacity(0.85))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            IconView(icon: Icons.chevronRight, size: 12, color: Color.white.opacity(0.3), lineWidth: 1.7)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .glassSurface(in: .rect(cornerRadius: Theme.R.lg))
    }
}

struct HighlightCard: View {
    let venue: Venue
    let showsDistance: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                IconView(icon: venue.category.icon, size: 12, color: .white, lineWidth: 1.6)
                Text(venue.category.label)
                    .font(Typo.sans(10.5, .semibold))
                    .tracking(1.4)
                    .textCase(.uppercase)
            }
            .foregroundStyle(Color.white.opacity(0.92))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.white.opacity(0.16), in: .capsule)

            Spacer(minLength: 0)

            Text(verbatim: venue.name)
                .font(Typo.serif(21))
                .tracking(-0.3)
                .lineSpacing(-3)
                .lineLimit(3)
                .multilineTextAlignment(.leading)

            if showsDistance {
                Text(verbatim: venue.distanceText)
                    .font(Typo.caption)
                    .foregroundStyle(Color.white.opacity(0.75))
            }
        }
        .foregroundStyle(.white)
        .frame(width: 196, height: 168, alignment: .topLeading)
        .padding(17)
        .background {
            LinearGradient(
                colors: [Color.white.opacity(0.16), .clear],
                startPoint: .topTrailing, endPoint: .center
            )
        }
        .background {
            venue.category.gradient
        }
        .clipShape(.rect(cornerRadius: Theme.R.cardLg))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.R.cardLg)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        }
    }
}

struct VenueChipCard: View {
    let venue: Venue
    let showsDistance: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            IconTile(
                icon: venue.category.icon,
                background: venue.category.tint.opacity(0.18),
                tint: venue.category.tint,
                lineWidth: 1.5
            )

            Spacer(minLength: 0)

            Text(verbatim: venue.name)
                .font(Typo.sans(14.5, .semibold))
                .tracking(Typo.Track.body)
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            if showsDistance {
                Text(verbatim: venue.distanceText)
                    .font(Typo.caption)
                    .foregroundStyle(venue.category.tint.opacity(0.85))
            }
        }
        .frame(width: 156, height: 150, alignment: .topLeading)
        .padding(15)
        .background {
            LinearGradient(
                colors: [venue.category.tint.opacity(0.14), Color.white.opacity(0.03)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
        .clipShape(.rect(cornerRadius: Theme.R.card))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.R.card)
                .stroke(venue.category.tint.opacity(0.22), lineWidth: 1)
        }
    }
}

struct MoreWithProCard: View {
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            IconView(icon: Icons.crown, size: 18, color: Theme.Palette.accentBright, lineWidth: 1.5)
                .frame(width: 34, height: 34)
                .background(Theme.Palette.accent.opacity(0.14), in: .rect(cornerRadius: Theme.R.chip))

            Text("\(count) more with Pro")
                .font(Typo.sans(14.5, .semibold))
                .multilineTextAlignment(.leading)

            Spacer(minLength: 0)

            Text("Unlock")
                .font(Typo.caption)
                .foregroundStyle(Theme.Palette.accent)
        }
        .frame(width: 156, height: 150, alignment: .topLeading)
        .padding(15)
        .background(
            LinearGradient(
                colors: [Theme.Palette.clay.opacity(0.18), Theme.Palette.plumDeep.opacity(0.18)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            ),
            in: .rect(cornerRadius: Theme.R.card)
        )
        .overlay {
            RoundedRectangle(cornerRadius: Theme.R.card)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        }
    }
}

struct MoodBoardCard: View {
    let board: MoodBoard

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Spacer(minLength: 0)
            Text(board.title)
                .font(Typo.serif(27))
                .tracking(-0.5)
            Text(board.subtitle)
                .font(Typo.footnote)
                .foregroundStyle(Color.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 146)
        .padding(20)
        .background(alignment: .topTrailing) {
            IconView(icon: board.icon, size: 26, color: Color.white.opacity(0.85), lineWidth: 1.3)
                .padding(18)
        }
        .background(DiagonalHatch(angle: .degrees(125), spacing: 11))
        .background(Theme.Grad.board(board.from, board.to))
        .clipShape(.rect(cornerRadius: Theme.R.cardLg))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.R.cardLg)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        }
    }
}

struct HighlightSkeleton: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SkeletonBlock(width: 34, height: 34, radius: 11)
            Spacer(minLength: 0)
            SkeletonBlock(width: 150, height: 16)
            SkeletonBlock(width: 100, height: 12)
        }
        .frame(width: 196, height: 168, alignment: .topLeading)
        .padding(17)
        .background(Theme.Surface.glassFill, in: .rect(cornerRadius: Theme.R.cardLg))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.R.cardLg)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        }
    }
}

struct ChipSkeleton: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SkeletonBlock(width: 34, height: 34, radius: 11)
            Spacer(minLength: 0)
            SkeletonBlock(width: 120, height: 14)
            SkeletonBlock(width: 70, height: 11)
        }
        .frame(width: 156, height: 150, alignment: .topLeading)
        .padding(15)
        .background(Theme.Surface.glassFill, in: .rect(cornerRadius: Theme.R.card))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.R.card)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        }
    }
}

struct RailSkeleton: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SkeletonBlock(width: 110, height: 11)
            ScrollView(.horizontal) {
                HStack(spacing: 11) {
                    ForEach(0..<3, id: \.self) { _ in ChipSkeleton() }
                }
                .padding(.horizontal, Theme.Metric.screenPadH)
            }
            .scrollDisabled(true)
            .scrollIndicators(.hidden)
            .padding(.horizontal, -Theme.Metric.screenPadH)
        }
    }
}
