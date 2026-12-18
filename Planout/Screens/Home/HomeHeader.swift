//
//  HomeHeader.swift
//  Planout
//

import SwiftUI

struct HomeHeader: View {
    let user: AuthenticatedUser?
    let locationName: String?
    var weather: EveningWeather? = nil
    let onAvatarTap: () -> Void
    let onLocationTap: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            TimelineView(.everyMinute) { context in
                VStack(alignment: .leading, spacing: 7) {
                    KickerText(
                        text: HomeViewModel.dateLine(at: context.date, weather: weather),
                        color: Theme.Ink.quaternary
                    )

                    Text(HomeViewModel.greeting(at: context.date, name: user?.givenName))
                        .font(Typo.title2)
                        .tracking(Typo.Track.title)
                        .prettyWrap()

                    locationLine
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            avatar
        }
    }

    @ViewBuilder
    private var locationLine: some View {
        Button(action: onLocationTap) {
            HStack(spacing: 7) {
                IconView(icon: Icons.pin, size: 14, color: Theme.Palette.accent, lineWidth: 1.5)
                if let locationName {
                    Text(verbatim: locationName)
                } else {
                    Text("Choose where you are")
                }
                IconView(icon: Icons.chevronRight, size: 10, color: Color.white.opacity(0.3), lineWidth: 1.7)
            }
            .font(Typo.footnote)
            .foregroundStyle(Theme.Ink.tertiary)
            .contentShape(.rect)
        }
        .buttonStyle(LiftButtonStyle())
        .contentTransition(.opacity)
        .animation(Theme.Motion.standard, value: locationName)
    }

    private var avatar: some View {
        Button(action: onAvatarTap) {
            Text(verbatim: user?.initials ?? "P")
                .font(Typo.serif(15))
                .tracking(0.5)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(
                    LinearGradient(
                        colors: [
                            Theme.Palette.clay.opacity(0.75),
                            Theme.Palette.plumDeep.opacity(0.75),
                        ],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ),
                    in: .circle
                )
                .overlay { Circle().stroke(Color.white.opacity(0.16), lineWidth: 1) }
        }
        .buttonStyle(LiftButtonStyle(pressedScale: 0.92))
        .accessibilityLabel("Profile")
    }
}
