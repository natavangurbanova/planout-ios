//
//  Theme.swift
//  Planout
//

import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

enum Theme {

    enum Palette {
        static let clay = Color(hex: 0xB5776A)
        static let plum = Color(hex: 0x7A5580)
        static let plumDeep = Color(hex: 0x6E5480)
        static let accent = Color(hex: 0xC98B76)
        static let accentBright = Color(hex: 0xE0AC94)
        static let accentHover = Color(hex: 0xDDA791)
        static let lilac = Color(hex: 0x9B86C4)
        static let sage = Color(hex: 0x86B39A)
        static let rose = Color(hex: 0xA96F66)
        static let danger = Color(hex: 0xE0897C)

        static let ink = Color(hex: 0x0B0A12)
        static let inkSoft = Color(hex: 0x15121D)
        static let void_ = Color(hex: 0x07060C)
        static let dusk = Color(hex: 0x1D1726)

        static let wine = Color(hex: 0x7A4A56)
        static let wineDeep = Color(hex: 0x5B3B4A)
        static let aubergine = Color(hex: 0x2E2338)

        static let launchTop = Color(hex: 0x2E2036)
        static let launchUpper = Color(hex: 0x241A2E)
        static let launchLower = Color(hex: 0x3A2740)
        static let launchDeep = Color(hex: 0x151020)
        static let iris = Color(hex: 0x0A0812)
        static let bloomCore = Color(hex: 0xFFEBDC)
        static let bloomMid = Color(hex: 0xE6B295)

        static let sky = Color(hex: 0x8AA9D6)
        static let blush = Color(hex: 0xCE8CA6)
        static let steel = Color(hex: 0x2F4763)

        static let navy = Color(hex: 0x243244)
        static let navyDeep = Color(hex: 0x1A1A2A)
        static let plumNight = Color(hex: 0x22203A)
        static let forest = Color(hex: 0x4C6B5C)
        static let forestDeep = Color(hex: 0x22322C)
    }

    enum Surface {
        static let selectedFill = Color(hex: 0xC98B76, opacity: 0.13)
        static let selectedStroke = Palette.accent
        static let optionFill = Color.white.opacity(0.045)
        static let optionStroke = Color.white.opacity(0.10)

        static let glassFill = Color.white.opacity(0.05)
        static let glassStroke = Color.white.opacity(0.11)
        static let hairline = Color.white.opacity(0.08)
    }

    enum Ink {
        static let primary = Color.white
        static let dim = Color.white.opacity(0.62)
        static let secondary = Color.white.opacity(0.55)
        static let tertiary = Color.white.opacity(0.48)
        static let quaternary = Color.white.opacity(0.35)
        static let faint = Color.white.opacity(0.20)
    }

    enum Grad {
        static let app = LinearGradient(
            colors: [Palette.ink, Palette.inkSoft],
            startPoint: .top, endPoint: .bottom
        )

        static let cta = LinearGradient(
            stops: [
                .init(color: Palette.clay, location: 0),
                .init(color: Palette.plum, location: 0.90),
            ],
            startPoint: .init(x: 0, y: 0.36), endPoint: .init(x: 1, y: 0.64)
        )

        static let launch = LinearGradient(
            stops: [
                .init(color: Palette.launchTop, location: 0),
                .init(color: Palette.launchUpper, location: 0.38),
                .init(color: Palette.launchLower, location: 0.66),
                .init(color: Palette.launchDeep, location: 1),
            ],
            startPoint: .init(x: 0.10, y: 0), endPoint: .init(x: 0.90, y: 1)
        )

        static let splash = LinearGradient(
            stops: [
                .init(color: Palette.clay, location: 0),
                .init(color: Palette.wine, location: 0.46),
                .init(color: Palette.aubergine, location: 1),
            ],
            startPoint: .init(x: 0.17, y: 0), endPoint: .init(x: 0.83, y: 1)
        )

        static let tonight = LinearGradient(
            stops: [
                .init(color: Palette.aubergine, location: 0),
                .init(color: Palette.wineDeep, location: 0.55),
                .init(color: Palette.rose, location: 1),
            ],
            startPoint: .init(x: 0.19, y: 0), endPoint: .init(x: 0.81, y: 1)
        )

        static let mark = LinearGradient(
            colors: [Palette.clay, Palette.plumDeep],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )

        static let glass = LinearGradient(
            colors: [Color.white.opacity(0.055), Color.white.opacity(0.02)],
            startPoint: .top, endPoint: .bottom
        )

        static let art = LinearGradient(
            colors: [Palette.clay.opacity(0.20), Palette.lilac.opacity(0.18)],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )

        static func board(_ from: Color, _ to: Color) -> LinearGradient {
            LinearGradient(colors: [from, to], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    enum R {
        static let chip: CGFloat = 12
        static let sm: CGFloat = 14
        static let md: CGFloat = 16
        static let lg: CGFloat = 18
        static let xl: CGFloat = 20
        static let button: CGFloat = 22
        static let card: CGFloat = 24
        static let cardLg: CGFloat = 26
        static let panel: CGFloat = 28
        static let hero: CGFloat = 30
        static let pill: CGFloat = 99
    }

    enum Metric {
        static let frame = CGSize(width: 402, height: 874)
        static let screenPadH: CGFloat = 22
        static let flowPadH: CGFloat = 26
        static let topPad: CGFloat = 58
        static let ctaHeight: CGFloat = 58
        static let authHeight: CGFloat = 56
        static let secondaryHeight: CGFloat = 48
        static let tabBarClearance: CGFloat = 32
    }

    enum Motion {
        static let quick = Animation.easeInOut(duration: 0.18)
        static let standard = Animation.easeInOut(duration: 0.30)
        static let slow = Animation.easeOut(duration: 0.40)
        static let liquid = Animation.spring(response: 0.42, dampingFraction: 0.68)
        static let press = Animation.spring(response: 0.22, dampingFraction: 0.72)
        static let rise = Animation.easeOut(duration: 0.90)
        static let advanceDelay: Duration = .milliseconds(260)
        static let loadingTick: Duration = .milliseconds(900)
        static let loadingTotal: Duration = .milliseconds(2700)
        static let acceptSettle: Duration = .milliseconds(700)
    }
}

extension View {
    func ctaShadow() -> some View {
        shadow(color: Theme.Palette.wine.opacity(0.40), radius: 18, x: 0, y: 14)
    }

    func heroShadow() -> some View {
        shadow(color: Theme.Palette.aubergine.opacity(0.60), radius: 24, x: 0, y: 20)
    }

    func markShadow() -> some View {
        shadow(color: Theme.Palette.plumDeep.opacity(0.40), radius: 21, x: 0, y: 16)
    }
}
