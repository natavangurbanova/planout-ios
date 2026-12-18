//
//  Chrome.swift
//  Planout
//

import SwiftUI

struct StarField: View {
    private struct Star {
        let x, y, size: CGFloat
        let color: Color
        let duration: Double
        let delay: Double
    }

    private static let stars: [Star] = [
        Star(x: 44, y: 120, size: 2, color: .white, duration: 4, delay: 0),
        Star(x: 210, y: 78, size: 2, color: .white, duration: 5.5, delay: 0.8),
        Star(x: 330, y: 190, size: 3, color: Theme.Palette.accent, duration: 6, delay: 1.4),
        Star(x: 290, y: 420, size: 2, color: .white, duration: 5, delay: 0.4),
        Star(x: 60, y: 620, size: 2, color: Theme.Palette.lilac, duration: 6.5, delay: 1.1),
    ]

    @State private var twinkling = false

    var body: some View {
        GeometryReader { geo in
            let sx = geo.size.width / Theme.Metric.frame.width
            let sy = geo.size.height / Theme.Metric.frame.height

            ForEach(Array(Self.stars.enumerated()), id: \.offset) { _, star in
                Circle()
                    .fill(star.color)
                    .frame(width: star.size, height: star.size)
                    .position(x: star.x * sx, y: star.y * sy)
                    .opacity(twinkling ? 0.8 : 0.12)
                    .animation(
                        .easeInOut(duration: star.duration)
                        .repeatForever(autoreverses: true)
                        .delay(star.delay),
                        value: twinkling
                    )
            }
        }
        .opacity(0.45)
        .allowsHitTesting(false)
        .onAppear { twinkling = true }
    }
}

struct RadialGlow: View {
    var color: Color
    var opacity: Double = 0.28
    var diameter: CGFloat = 300
    var blur: CGFloat = 0
    var falloff: Double = 0.68

    var body: some View {
        Circle()
            .fill(
                RadialGradient(
                    stops: [
                        .init(color: color.opacity(opacity), location: 0),
                        .init(color: color.opacity(0), location: falloff),
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: diameter / 2
                )
            )
            .frame(width: diameter, height: diameter)
            .blur(radius: blur)
            .allowsHitTesting(false)
    }
}

struct BreathingGlow: View {
    var color: Color = Theme.Palette.accent
    var diameter: CGFloat = 300

    @State private var breathing = false

    var body: some View {
        RadialGlow(color: color, opacity: 0.28, diameter: diameter, blur: 0, falloff: 0.72)
            .opacity(breathing ? 0.9 : 0.5)
            .animation(.easeInOut(duration: 6).repeatForever(autoreverses: true), value: breathing)
            .onAppear { breathing = true }
    }
}

struct HaloOrb: View {
    var size: CGFloat = 86

    @State private var animating = false

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Theme.Palette.accent.opacity(0.9), Theme.Palette.accent.opacity(0)],
                        center: .center, startRadius: 0, endRadius: size * 0.95
                    )
                )
                .frame(width: size * 1.9, height: size * 1.9)
                .scaleEffect(animating ? 1.32 : 1)
                .opacity(animating ? 0.07 : 0.32)
                .animation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true), value: animating)

            Circle()
                .fill(Theme.Grad.mark)
                .frame(width: size, height: size)
                .scaleEffect(animating ? 1.1 : 1)
                .opacity(animating ? 1 : 0.9)
                .markShadow()
                .animation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true), value: animating)
        }
        .allowsHitTesting(false)
        .onAppear { animating = true }
    }
}

struct DiagonalHatch: View {
    var angle: Angle = .degrees(118)
    var spacing: CGFloat = 12
    var lineWidth: CGFloat = 1
    var color: Color = Color.white.opacity(0.05)

    var body: some View {
        GeometryReader { geo in
            let diagonal = sqrt(geo.size.width * geo.size.width + geo.size.height * geo.size.height)
            Canvas { context, _ in
                var x: CGFloat = -diagonal
                while x <= diagonal {
                    let rect = CGRect(x: x, y: -diagonal / 2, width: lineWidth, height: diagonal * 2)
                    context.fill(Path(rect), with: .color(color))
                    x += spacing
                }
            }
            .frame(width: diagonal * 2, height: diagonal * 2)
            .rotationEffect(angle)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .allowsHitTesting(false)
    }
}

struct SweepShine: View {
    @State private var sweeping = false

    var body: some View {
        GeometryReader { geo in
            LinearGradient(
                colors: [.clear, Color.white.opacity(0.13), .clear],
                startPoint: .leading, endPoint: .trailing
            )
            .frame(width: geo.size.width * 0.6, height: geo.size.height * 1.2)
            .rotationEffect(.degrees(8))
            .offset(x: sweeping ? geo.size.width * 1.6 : -geo.size.width * 0.6,
                    y: -geo.size.height * 0.1)
            .animation(.easeInOut(duration: 8).repeatForever(autoreverses: false), value: sweeping)
        }
        .allowsHitTesting(false)
        .onAppear { sweeping = true }
    }
}
