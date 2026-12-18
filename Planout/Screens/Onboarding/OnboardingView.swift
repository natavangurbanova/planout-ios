//
//  OnboardingView.swift
//  Planout
//
//  Created by Natavan Gurbanova on 25.08.26.
//

import SwiftUI

struct OnboardingView: View {
    @Environment(AppRouter.self) private var router
    
    private var page: OnboardingPage {
        PlanData.onboarding[min(router.onboardingPage, PlanData.onboarding.count - 1)]
    }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            VStack(spacing: 34) {
                ArtPanel(art: page.art)
                
                VStack(alignment: .leading, spacing: 14) {
                    KickerText(text: page.kicker, tracking: Typo.Track.kickerTight)
                    
                    Text(page.title)
                        .font(Typo.display)
                        .tracking(Typo.Track.display)
                        .lineSpacing(-2)
                        .prettyWrap()
                    
                    Text(page.subtitle)
                        .font(Typo.bodyRegular)
                        .foregroundStyle(Theme.Ink.secondary)
                        .lineSpacing(4)
                        .prettyWrap()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .id(router.onboardingPage)
                .transition(.opacity.combined(with: .offset(y: 10)))
            }
            .frame(maxHeight: .infinity)
            
            footer
        }
        .padding(.horizontal, Theme.Metric.flowPadH)
        .padding(.top, Theme.Metric.topPad)
        .padding(.bottom, 34)
    }
    
    private var header: some View {
        HStack {
            KickerText(text: "Planout", tracking: Typo.Track.kickerWide)
            Spacer()
            Button { router.go(.signin) } label: {
                Text("Skip")
                    .font(Typo.subhead)
                    .foregroundStyle(Theme.Ink.secondary)
                    .padding(.vertical, 10)
                    .padding(.leading, 20)
                    .contentShape(.rect)
            }
            .buttonStyle(LiftButtonStyle())
            .padding(.vertical, -10)
        }
    }
    
    private var footer: some View {
        VStack(spacing: 22) {
            HStack(spacing: 7) {
                ForEach(0..<PlanData.onboarding.count, id: \.self) { index in
                    let active = index == router.onboardingPage
                    Capsule()
                        .fill(active ? Theme.Palette.accent : Theme.Ink.faint)
                        .frame(width: active ? 20 : 5, height: 5)
                        .animation(.easeInOut(duration: 0.4), value: router.onboardingPage)
                }
            }
            
            PrimaryButton(title: page.cta) { router.advanceOnboarding() }
        }
    }
}

private struct ArtPanel: View {
    let art: OnboardingArt

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floating = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { context in
            let breath = reduceMotion ? 1 : 0.8 + 0.2 * sin(context.date.timeIntervalSinceReferenceDate * 2 * .pi / 5)
            Canvas { canvas, size in
                OnboardingScene.draw(art, in: &canvas, size: size, glow: breath)
            }
        }
        .id(art)
        .transition(.opacity)
        .frame(maxWidth: .infinity)
        .frame(height: 262)
        .background(Theme.Grad.art, in: .rect(cornerRadius: Theme.R.panel))
        .clipShape(.rect(cornerRadius: Theme.R.panel))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.R.panel)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        }
        .offset(y: floating && !reduceMotion ? -6 : 0)
        .animation(.easeInOut(duration: 3.5).repeatForever(autoreverses: true), value: floating)
        .animation(Theme.Motion.slow, value: art)
        .onAppear { floating = true }
        .accessibilityHidden(true)
    }
}

private enum OnboardingScene {
    private static let stroke = Theme.Palette.markStem
    private static let cardFill = Theme.Palette.iconTop
    private static let building = Color(hex: 0x17121F)

    static func draw(_ art: OnboardingArt, in context: inout GraphicsContext, size: CGSize, glow: Double) {
        let scale = min(size.width / 140, size.height / 100) * 0.92
        context.translateBy(x: (size.width - 140 * scale) / 2, y: (size.height - 100 * scale) / 2)
        context.scaleBy(x: scale, y: scale)

        switch art {
        case .horizon: horizon(&context, glow: glow)
        case .onePlan: onePlan(&context, glow: glow)
        case .city: city(&context, glow: glow)
        case .nextCard: nextCard(&context, glow: glow)
        }
    }

    private static func horizon(_ c: inout GraphicsContext, glow: Double) {
        halo(&c, at: CGPoint(x: 70, y: 56), radius: 34, glow: glow)
        halfSun(&c, center: CGPoint(x: 70, y: 58), radius: 22)
        line(&c, from: CGPoint(x: 36, y: 58), to: CGPoint(x: 104, y: 58), width: 2)
        line(&c, from: CGPoint(x: 56, y: 66), to: CGPoint(x: 84, y: 66), width: 2, opacity: 0.5)
        line(&c, from: CGPoint(x: 63, y: 73), to: CGPoint(x: 77, y: 73), width: 2, opacity: 0.28)
    }

    private static func onePlan(_ c: inout GraphicsContext, glow: Double) {
        card(&c, CGRect(x: 24, y: 12, width: 72, height: 54), fill: .white.opacity(0.04), edge: .white.opacity(0.08))
        card(&c, CGRect(x: 33, y: 19, width: 72, height: 54), fill: .white.opacity(0.06), edge: .white.opacity(0.1))
        sunsetCard(&c, CGRect(x: 44, y: 28, width: 72, height: 54), glow: glow)
    }

    private static func city(_ c: inout GraphicsContext, glow: Double) {
        halo(&c, at: CGPoint(x: 70, y: 42), radius: 30, glow: glow)
        let sun = CGRect(x: 55, y: 29, width: 30, height: 30)
        c.fill(Path(ellipseIn: sun), with: sunShading(top: sun.minY, bottom: sun.maxY))

        let towers: [CGRect] = [
            CGRect(x: 12, y: 58, width: 14, height: 30), CGRect(x: 28, y: 48, width: 12, height: 40),
            CGRect(x: 42, y: 62, width: 16, height: 26), CGRect(x: 60, y: 54, width: 14, height: 34),
            CGRect(x: 76, y: 44, width: 12, height: 44), CGRect(x: 90, y: 60, width: 14, height: 28),
            CGRect(x: 106, y: 66, width: 20, height: 22),
        ]
        for tower in towers { c.fill(Path(tower), with: .color(building)) }
        line(&c, from: CGPoint(x: 6, y: 88), to: CGPoint(x: 134, y: 88), width: 2)

        let windows: [CGPoint] = [
            CGPoint(x: 32, y: 54), CGPoint(x: 63, y: 60), CGPoint(x: 80, y: 52),
            CGPoint(x: 80, y: 64), CGPoint(x: 110, y: 72), CGPoint(x: 16, y: 66),
        ]
        for window in windows {
            c.fill(Path(CGRect(x: window.x, y: window.y, width: 2, height: 3)),
                   with: .color(Theme.Palette.accentBright.opacity(0.75)))
        }
    }

    private static func nextCard(_ c: inout GraphicsContext, glow: Double) {
        halo(&c, at: CGPoint(x: 70, y: 50), radius: 40, glow: glow)

        let dusk = CGRect(x: 36, y: 28, width: 44, height: 44)
        c.fill(
            Path(ellipseIn: dusk),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0xC9B8E8, opacity: 0.55), Color(hex: 0x7A5F9E, opacity: 0.55)]),
                startPoint: CGPoint(x: 0, y: dusk.minY), endPoint: CGPoint(x: 0, y: dusk.maxY)
            )
        )

        let sun = CGRect(x: 60, y: 28, width: 44, height: 44)
        c.fill(Path(ellipseIn: sun), with: sunShading(top: sun.minY, bottom: sun.maxY))
    }

    private static func sunsetCard(_ c: inout GraphicsContext, _ rect: CGRect, glow: Double) {
        card(&c, rect, fill: cardFill, edge: stroke.opacity(0.35))
        var inside = c
        inside.clip(to: Path(roundedRect: rect, cornerRadius: 9))
        let horizonY = rect.minY + 36
        let center = CGPoint(x: rect.midX, y: horizonY)
        halo(&inside, at: center, radius: 20, glow: glow)
        halfSun(&inside, center: center, radius: 12)
        line(&inside, from: CGPoint(x: rect.minX + 10, y: horizonY), to: CGPoint(x: rect.maxX - 10, y: horizonY), width: 1.5)
    }

    private static func card(_ c: inout GraphicsContext, _ rect: CGRect, fill: Color, edge: Color) {
        let shape = Path(roundedRect: rect, cornerRadius: 9)
        c.fill(shape, with: .color(fill))
        c.stroke(shape, with: .color(edge), lineWidth: 0.8)
    }

    private static func halfSun(_ c: inout GraphicsContext, center: CGPoint, radius: CGFloat) {
        var half = Path()
        half.addArc(center: center, radius: radius, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
        half.closeSubpath()
        c.fill(half, with: sunShading(top: center.y - radius, bottom: center.y))
    }

    private static func sunShading(top: CGFloat, bottom: CGFloat) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(stops: [
                .init(color: Theme.Palette.sunTop, location: 0),
                .init(color: Theme.Palette.accentBright, location: 0.55),
                .init(color: Theme.Palette.clay, location: 1),
            ]),
            startPoint: CGPoint(x: 0, y: top), endPoint: CGPoint(x: 0, y: bottom)
        )
    }

    private static func halo(_ c: inout GraphicsContext, at center: CGPoint, radius: CGFloat, glow: Double) {
        let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        c.fill(
            Path(ellipseIn: rect),
            with: .radialGradient(
                Gradient(colors: [Theme.Palette.accentBright.opacity(0.45 * glow), Theme.Palette.accentBright.opacity(0)]),
                center: center, startRadius: 0, endRadius: radius
            )
        )
    }

    private static func line(_ c: inout GraphicsContext, from: CGPoint, to: CGPoint, width: CGFloat, opacity: Double = 1) {
        var path = Path()
        path.move(to: from)
        path.addLine(to: to)
        c.stroke(path, with: .color(stroke.opacity(opacity)), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }
}

#Preview {
    ZStack {
        Theme.Grad.app.ignoresSafeArea()
        OnboardingView()
    }
    .environment(AppRouter())
    .preferredColorScheme(.dark)
}
