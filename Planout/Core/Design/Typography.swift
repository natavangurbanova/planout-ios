//
//  Typography.swift
//  Planout
//

import SwiftUI

enum Typo {

    static func serif(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static func sans(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }

    static let wordmark = serif(46, .light)
    static let heroTitle = serif(44)
    static let display = serif(38)
    static let title1 = serif(32)
    static let title2 = serif(29)
    static let title3 = serif(25)
    static let title4 = serif(21)

    static let bodyLg = sans(16.5, .semibold)
    static let body = sans(16, .semibold)
    static let bodyRegular = sans(15.5)
    static let callout = sans(15)
    static let subhead = sans(14)
    static let footnote = sans(13)
    static let caption = sans(12.5)
    static let caption2 = sans(11.5)
    static let micro = sans(10)

    static let kicker = sans(10.5, .semibold)

    enum Track {
        static let wordmark: CGFloat = 9
        static let kicker: CGFloat = 2.2
        static let kickerWide: CGFloat = 2.6
        static let kickerTight: CGFloat = 2.0
        static let pill: CGFloat = 1
        static let art: CGFloat = 1.5
        static let hero: CGFloat = -1
        static let display: CGFloat = -0.6
        static let heroTight: CGFloat = -0.7
        static let title: CGFloat = -0.3
        static let body: CGFloat = -0.2
        static let tight: CGFloat = -0.1
    }
}

struct KickerText: View {
    let text: LocalizedStringResource
    var color: Color = Theme.Palette.accent
    var tracking: CGFloat = Typo.Track.kicker

    var body: some View {
        Text(text)
            .textCase(.uppercase)
            .font(Typo.kicker)
            .tracking(tracking)
            .foregroundStyle(color)
    }
}

extension View {
    func prettyWrap() -> some View {
        self.multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}
