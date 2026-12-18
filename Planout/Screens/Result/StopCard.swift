//
//  StopCard.swift
//  Planout
//

import MapKit
import SwiftUI

struct StopCard: View {
    let step: PlanStep
    let number: Int
    let plan: EveningPlan
    let scene: MKLookAroundScene?
    @Binding var directionsFor: Venue?
    let onSwap: () -> Void
    let onUseBackup: (Venue) -> Void
    let onReport: (Venue) -> Void
    let onPlaceCard: (Venue) -> Void

    @Environment(\.openURL) private var openURL
    @Environment(PlaceLinkStore.self) private var places: PlaceLinkStore?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let scene {
                LookAroundPreview(initialScene: scene, allowsNavigation: true, showsRoadLabels: false, badgePosition: .bottomTrailing)
                    .frame(height: 138)
                    .transition(.opacity)
                    .accessibilityLabel("Street view of \(step.title)")
            }
            details
                .padding(16)
                .task(id: step.venue?.id) {
                    if let venue = step.venue { await places?.load(venue) }
                }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.Grad.glass)
        .clipShape(.rect(cornerRadius: 22))
        .overlay { RoundedRectangle(cornerRadius: 22).stroke(Color.white.opacity(0.09), lineWidth: 1) }
        .animation(Theme.Motion.slow, value: scene == nil)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    if step.venue != nil { StopNumber(number: number, size: 22) }
                    Text(verbatim: step.timeText)
                        .font(Typo.sans(13, .semibold))
                        .monospacedDigit()
                        .foregroundStyle(Theme.Palette.accentBright)
                    Text(step.role?.label ?? step.activity.shortLabel)
                        .textCase(.uppercase)
                        .font(Typo.kicker)
                        .tracking(1.6)
                        .foregroundStyle(Color.white.opacity(0.45))
                }
                Spacer()
                if let cost = step.estimatedCost {
                    Text(verbatim: cost > 0 ? (step.costNote ?? plan.money(cost)) : String(localized: "Free"))
                        .font(Typo.caption)
                        .monospacedDigit()
                        .foregroundStyle(cost > 0 ? Color.white.opacity(0.45) : Theme.Palette.sage)
                        .lineLimit(1)
                }
            }

            HStack(alignment: .top, spacing: 12) {
                if let venue = step.venue {
                    PlaceThumb(category: venue.category, activity: step.activity, role: step.role, size: 56)
                } else if scene == nil {
                    PlaceThumb(category: nil, activity: step.activity, role: step.role, size: 56)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: step.title)
                        .font(Typo.serif(21))
                        .tracking(Typo.Track.body)
                        .prettyWrap()
                    if let meta = plan.meta(for: step) {
                        Text(verbatim: meta)
                            .font(Typo.caption)
                            .foregroundStyle(Color.white.opacity(0.45))
                            .prettyWrap()
                    }
                    if let venue = step.venue, let links = places?.links(for: venue) {
                        PlaceLinkRow(links: links)
                            .padding(.top, 6)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let why = step.why ?? (step.venue == nil ? step.detail : nil) {
                HStack(alignment: .top, spacing: 7) {
                    IconView(icon: Icons.sparkle, size: 13, color: Theme.Palette.accentBright, lineWidth: 1.7)
                        .padding(.top, 2)
                    Text(verbatim: why)
                        .font(Typo.footnote)
                        .foregroundStyle(Color.white.opacity(0.7))
                        .lineSpacing(2)
                        .prettyWrap()
                }
            } else if let venue = step.venue {
                PlaceAbout(venue: venue, fallback: step.suggestion ?? "")
            }

            if let backup = step.backup, let venue = step.venue {
                backupRow(backup, for: venue)
            }

            if let venue = step.venue {
                actions(for: venue)
            }
        }
    }

    private func actions(for venue: Venue) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 6) {
                StopAction(title: "Directions", icon: Icons.locate) { directionsFor = venue }
                    .directionsChooser(for: Binding(
                        get: { directionsFor?.id == venue.id ? directionsFor : nil },
                        set: { directionsFor = $0 }
                    ))
                if PlaceCard.isAvailable(for: venue) {
                    StopAction(title: "Hours", icon: Icons.clock) { onPlaceCard(venue) }
                }
                if let call = venue.callURL {
                    StopAction(title: "Call", icon: Icons.phone) { openURL(call) }
                }
                StopAction(title: "Swap", icon: Icons.refresh, action: onSwap)
            }
            Button("Report a problem") { onReport(venue) }
                .font(Typo.caption)
                .foregroundStyle(Color.white.opacity(0.4))
                .frame(maxWidth: .infinity)
                .frame(minHeight: 28)
                .contentShape(.rect)
        }
        .padding(.top, 2)
    }

    private func backupRow(_ backup: Venue, for venue: Venue) -> some View {
        Button { onUseBackup(backup) } label: {
            HStack(spacing: 10) {
                IconView(icon: Icons.pin, size: 15, color: Theme.Palette.accentBright, lineWidth: 1.6)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Second option")
                        .font(Typo.caption2)
                        .foregroundStyle(Color.white.opacity(0.45))
                    Text("\(Text(verbatim: backup.name).fontWeight(.semibold)), \(Venue.walkingMinutes(for: venue.distance(to: backup))) min away")
                        .font(Typo.footnote)
                        .foregroundStyle(Color.white.opacity(0.85))
                        .prettyWrap()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text("Switch")
                    .font(Typo.sans(12.5, .semibold))
                    .foregroundStyle(Theme.Palette.accentBright)
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                    .background(Theme.Palette.accentBright.opacity(0.14), in: .capsule)
            }
            .padding(.leading, 12)
            .padding(.trailing, 8)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.04), in: .rect(cornerRadius: Theme.R.chip))
            .overlay { RoundedRectangle(cornerRadius: Theme.R.chip).stroke(Color.white.opacity(0.07), lineWidth: 1) }
            .contentShape(.rect(cornerRadius: Theme.R.chip))
        }
        .buttonStyle(LiftButtonStyle())
        .accessibilityHint("Switch to this place")
    }
}
