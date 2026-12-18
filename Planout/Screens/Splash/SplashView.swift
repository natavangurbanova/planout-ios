//
//  SplashView.swift
//  Planout
//
//  Created by Natavan Gurbanova on 25.08.26.
//

import SwiftUI

struct SplashView: View {
    @Environment(AppRouter.self) private var router
    @Environment(SessionStore.self) private var session
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    private static let loopDuration: Double = 5.6
    private static let holdFraction: Double = 0.78
    private static let markSize: CGFloat = 320
    private static let markRise: CGFloat = 100
    
    @State private var start = Date.now
    @State private var finished = false
    
    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation(paused: finished)) { context in
                stage(progress: progress(at: context.date), size: geo.size)
            }
        }
        .ignoresSafeArea()
        .contentShape(.rect)
        .onTapGesture(perform: advance)
        .task {
            guard !reduceMotion else {
                finished = true
                return
            }
            try? await Task.sleep(for: .seconds(Self.loopDuration * Self.holdFraction))
            finished = true
            try? await Task.sleep(for: .seconds(0.6))
            guard !Task.isCancelled else { return }
            advance()
        }
    }
    
    private func advance() {
        Task {
            while session.isRestoring {
                try? await Task.sleep(for: .milliseconds(40))
            }
            guard router.screen == .splash else { return }

            if let restored = router.consumeRestore() {
                router.go(restored)
            } else {
                router.go(session.isSignedIn ? .home : (router.hasSeenOnboarding ? .signin : .onboarding))
            }
        }
    }
    
    private func progress(at date: Date) -> Double {
        guard !reduceMotion else { return Self.holdFraction }
        return min(date.timeIntervalSince(start) / Self.loopDuration, Self.holdFraction)
    }
    
    @ViewBuilder
    private func stage(progress p: Double, size: CGSize) -> some View {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let markY = center.y - Self.markRise
        
        ZStack {
            Theme.Grad.launch
            
            Group {
                glow(progress: p)
                mark(progress: p)
            }
            .position(x: center.x, y: markY)
            
            lockup(progress: p)
                .position(x: center.x, y: center.y + 77)
            
            Theme.Palette.void_
                .opacity(Tracks.blackout.value(at: p))
                .allowsHitTesting(false)
        }
    }
    
    @ViewBuilder
    private func mark(progress p: Double) -> some View {
        ZStack {
            PlanoutSun()
                .scaleEffect(x: Tracks.sunScale.value(at: p), y: 1, anchor: UnitPoint(x: 77.0 / 170, y: 0.5))
                .opacity(Tracks.sunOpacity.value(at: p))
            PlanoutStem(progress: Tracks.stemTrim.value(at: p))
        }
        .frame(width: Self.markSize, height: Self.markSize)
        .shadow(color: Theme.Palette.accent.opacity(0.35), radius: 10)
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func glow(progress p: Double) -> some View {
        let scale = Self.markSize / 170
        Circle()
            .fill(
                RadialGradient(
                    stops: [
                        .init(color: Theme.Palette.bloomCore.opacity(0.50), location: 0),
                        .init(color: Theme.Palette.bloomCore.opacity(0.34), location: 0.12),
                        .init(color: Theme.Palette.bloomMid.opacity(0.18), location: 0.30),
                        .init(color: Theme.Palette.accent.opacity(0.08), location: 0.52),
                        .init(color: Theme.Palette.accent.opacity(0.025), location: 0.76),
                        .init(color: Theme.Palette.accent.opacity(0), location: 1),
                    ],
                    center: .center, startRadius: 0, endRadius: 270
                )
            )
            .frame(width: 540, height: 540)
            .offset(x: (80 - 85) * scale, y: (72 - 85) * scale)
            .scaleEffect(Tracks.glowScale.value(at: p))
            .opacity(Tracks.glowOpacity.value(at: p))
            .allowsHitTesting(false)
    }
    
    @ViewBuilder
    private func lockup(progress p: Double) -> some View {
        VStack(spacing: 22) {
            Text("PLANOUT")
                .font(Typo.serif(44, .light))
                .tracking(9)
                .padding(.leading, 9)
                .offset(y: Tracks.wordOffset.value(at: p))
                .opacity(Tracks.wordOpacity.value(at: p))
            
            Rectangle()
                .fill(.white)
                .frame(width: 46, height: 1)
                .scaleEffect(x: Tracks.ruleScaleX.value(at: p), y: 1)
                .opacity(Tracks.ruleOpacity.value(at: p))
            
            Text("Your evening, decided.")
                .font(Typo.bodyRegular)
                .tracking(0.3)
                .offset(y: Tracks.tagOffset.value(at: p))
                .opacity(Tracks.tagOpacity.value(at: p))
        }
        .allowsHitTesting(false)
    }
    
}

private enum Tracks {
    static let blackout = KeyframeTrack([.init(0, 1), .init(0.07, 0)])
    
    private static let markEase = CubicBezier(0.3, 0.9, 0.25, 1)
    static let stemTrim = KeyframeTrack(
        [.init(0, 0), .init(0.04, 0), .init(0.26, 1)], easing: CubicBezier(0.45, 0, 0.2, 1)
    )
    static let sunScale = KeyframeTrack(
        [.init(0, 0), .init(0.22, 0), .init(0.36, 1)], easing: markEase
    )
    static let sunOpacity = KeyframeTrack(
        [.init(0, 0), .init(0.22, 0), .init(0.29, 1)], easing: markEase
    )
    
    private static let glowEase = CubicBezier(0.45, 0, 0.35, 1)
    static let glowOpacity = KeyframeTrack(
        [.init(0, 0), .init(0.24, 0), .init(0.52, 1)], easing: glowEase
    )
    static let glowScale = KeyframeTrack(
        [.init(0, 0.55), .init(0.24, 0.55), .init(0.52, 1)], easing: glowEase
    )
    
    private static let lockupEase = CubicBezier(0.3, 0, 0.15, 1)
    static let wordOpacity = KeyframeTrack(
        [.init(0, 0), .init(0.40, 0), .init(0.55, 1)], easing: lockupEase
    )
    static let wordOffset = KeyframeTrack(
        [.init(0, 8), .init(0.40, 8), .init(0.55, 0)], easing: lockupEase
    )
    static let ruleOpacity = KeyframeTrack(
        [.init(0, 0), .init(0.47, 0), .init(0.60, 0.5)], easing: lockupEase
    )
    static let ruleScaleX = KeyframeTrack(
        [.init(0, 0), .init(0.47, 0), .init(0.60, 1)], easing: lockupEase
    )
    static let tagOpacity = KeyframeTrack(
        [.init(0, 0), .init(0.52, 0), .init(0.68, 0.82)], easing: lockupEase
    )
    static let tagOffset = KeyframeTrack(
        [.init(0, 5), .init(0.52, 5), .init(0.68, 0)], easing: lockupEase
    )
}

#Preview {
    SplashView()
        .environment(AppRouter())
        .environment(SessionStore())
        .preferredColorScheme(.dark)
}
