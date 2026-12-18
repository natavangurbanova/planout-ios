//
//  AppIconMark.swift
//  Planout
//

import SwiftUI

extension Theme.Palette {
    static let markStem = Color(hex: 0xF2C7AE)
    static let sunTop = Color(hex: 0xF6D5BF)

    static let iconTop = Color(hex: 0x3E2E4C)
    static let iconMid = Color(hex: 0x241C30)
    static let iconDeep = Color(hex: 0x100D1A)
}

private enum MarkGeometry {
    static let canvas: CGFloat = 170
    static let stemX: CGFloat = 72
    static let stemTop: CGFloat = 46
    static let stemBottom: CGFloat = 124
    static let stemWidth: CGFloat = 7
    static let sunCenter = CGPoint(x: 77, y: 72)
    static let sunRadius: CGFloat = 26
    static let haloCenter = CGPoint(x: 80, y: 72)
    static let haloRadius: CGFloat = 52
}

struct PlanoutStem: View {
    var progress: CGFloat = 1

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / MarkGeometry.canvas
            context.scaleBy(x: scale, y: scale)

            var line = Path()
            line.move(to: CGPoint(x: MarkGeometry.stemX, y: MarkGeometry.stemBottom))
            line.addLine(to: CGPoint(x: MarkGeometry.stemX, y: MarkGeometry.stemTop))

            context.stroke(
                line.trimmedPath(from: 0, to: progress),
                with: .color(Theme.Palette.markStem),
                style: StrokeStyle(lineWidth: MarkGeometry.stemWidth, lineCap: .round)
            )
        }
    }
}

struct PlanoutSun: View {
    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / MarkGeometry.canvas
            context.scaleBy(x: scale, y: scale)

            let center = MarkGeometry.sunCenter
            let radius = MarkGeometry.sunRadius
            var half = Path()
            half.addArc(center: center, radius: radius, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
            half.closeSubpath()

            context.fill(
                half,
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: Theme.Palette.sunTop, location: 0),
                        .init(color: Theme.Palette.accentBright, location: 0.55),
                        .init(color: Theme.Palette.clay, location: 1),
                    ]),
                    startPoint: CGPoint(x: center.x, y: center.y - radius),
                    endPoint: CGPoint(x: center.x, y: center.y + radius)
                )
            )
        }
    }
}

struct PlanoutHalo: View {
    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / MarkGeometry.canvas
            context.scaleBy(x: scale, y: scale)

            let center = MarkGeometry.haloCenter
            let radius = MarkGeometry.haloRadius
            context.fill(
                Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
                with: .radialGradient(
                    Gradient(colors: [Theme.Palette.accentBright.opacity(0.5), Theme.Palette.accentBright.opacity(0)]),
                    center: center, startRadius: 0, endRadius: radius
                )
            )
        }
    }
}

struct PlanoutMark: View {
    var body: some View {
        ZStack {
            PlanoutHalo()
            PlanoutSun()
            PlanoutStem()
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

struct AppIconArtwork: View {
    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)

            ZStack {
                LinearGradient(
                    stops: [
                        .init(color: Theme.Palette.iconTop, location: 0),
                        .init(color: Theme.Palette.iconMid, location: 0.48),
                        .init(color: Theme.Palette.iconDeep, location: 1),
                    ],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )

                RadialGradient(
                    stops: [
                        .init(color: Theme.Palette.accent.opacity(0.35), location: 0),
                        .init(color: Theme.Palette.accent.opacity(0), location: 1),
                    ],
                    center: UnitPoint(x: 0.18, y: 0.05),
                    startRadius: 0,
                    endRadius: side * 0.7
                )

                PlanoutMark()
            }
            .frame(width: side, height: side)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

#Preview("App icon") {
    VStack(spacing: 32) {
        AppIconArtwork()
            .frame(width: 300, height: 300)
            .clipShape(.rect(cornerRadius: 68))

        HStack(spacing: 20) {
            ForEach([120.0, 87.0, 60.0, 44.0, 29.0], id: \.self) { size in
                AppIconArtwork()
                    .frame(width: size, height: size)
                    .clipShape(.rect(cornerRadius: size * 0.2237))
            }
        }
    }
    .padding(40)
    .background(Theme.Grad.app)
}
