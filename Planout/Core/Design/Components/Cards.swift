//
//  Cards.swift
//  Planout
//

import SwiftUI

struct GlassCard<Content: View>: View {
    var cornerRadius: CGFloat = Theme.R.hero
    var padding: EdgeInsets = EdgeInsets(top: 30, leading: 24, bottom: 26, trailing: 24)
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .glassSurface(in: .rect(cornerRadius: cornerRadius))
    }
}

struct IconTile: View {
    let icon: Icon
    var size: CGFloat = 34
    var iconSize: CGFloat = 17
    var cornerRadius: CGFloat = Theme.R.chip
    var background: Color = Theme.Palette.ink.opacity(0.32)
    var tint: Color = Color.white.opacity(0.92)
    var lineWidth: CGFloat = 1.4

    var body: some View {
        IconView(icon: icon, size: iconSize, color: tint, lineWidth: lineWidth)
            .frame(width: size, height: size)
            .background(background, in: .rect(cornerRadius: cornerRadius))
    }
}

struct PillChip: View {
    let text: Text
    var icon: Icon? = nil
    var tint: Color = Color.white.opacity(0.72)
    var strokeColor: Color = Color.white.opacity(0.28)

    var body: some View {
        HStack(spacing: 7) {
            if let icon {
                IconView(icon: icon, size: 12, color: tint, lineWidth: 1.6)
            }
            text
                .font(Typo.caption2)
                .tracking(Typo.Track.pill)
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 11)
        .padding(.vertical, 5)
        .overlay {
            Capsule().stroke(strokeColor, lineWidth: 1)
        }
    }
}
