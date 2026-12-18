//
//  Buttons.swift
//  Planout
//

import SwiftUI

struct PrimaryButton: View {
    let title: LocalizedStringResource
    var icon: Icon? = nil
    var height: CGFloat = Theme.Metric.ctaHeight
    var cornerRadius: CGFloat = Theme.R.button
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Text(title)
                    .font(Typo.bodyLg)
                    .tracking(Typo.Track.body)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                if let icon {
                    IconView(icon: icon, size: 17, color: .white, lineWidth: 1.6)
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(Theme.Grad.cta, in: .rect(cornerRadius: cornerRadius))
            .ctaShadow()
        }
        .buttonStyle(LiftButtonStyle())
    }
}

struct SecondaryButton: View {
    let title: LocalizedStringResource
    var icon: Icon? = nil
    var height: CGFloat = Theme.Metric.secondaryHeight
    var cornerRadius: CGFloat = Theme.R.md
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon {
                    IconView(icon: icon, size: 15, color: Theme.Palette.accent, lineWidth: 1.6)
                }
                Text(title)
                    .font(Typo.subhead)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(Color.white.opacity(0.8))
            .frame(maxWidth: .infinity)
            .frame(height: height)
        }
        .buttonStyle(GlassButtonStyle(in: .rect(cornerRadius: cornerRadius)))
    }
}

struct OutlineAuthButton: View {
    let title: LocalizedStringResource
    var icon: Icon? = nil
    var isLoading: Bool = false
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                } else {
                    if let icon {
                        IconView(icon: icon, size: 18, color: Color.white.opacity(0.85), lineWidth: 1.5)
                    }
                    Text(title).font(Typo.sans(16.5, .medium))
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: Theme.Metric.authHeight)
        }
        .buttonStyle(GlassButtonStyle(in: .rect(cornerRadius: Theme.R.xl)))
        .disabled(!isEnabled || isLoading)
        .animation(Theme.Motion.standard, value: isLoading)
    }
}

struct OnCardButton: View {
    let title: LocalizedStringResource
    var icon: Icon? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Text(title).font(Typo.body).lineLimit(1).minimumScaleFactor(0.85)
                if let icon {
                    IconView(icon: icon, size: 16, color: .white, lineWidth: 1.6)
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
        }
        .buttonStyle(GlassButtonStyle(in: .rect(cornerRadius: Theme.R.lg), tint: Theme.Palette.ink.opacity(0.35)))
    }
}

struct PlainTextButton: View {
    let title: LocalizedStringResource
    var font: Font = Typo.callout
    var color: Color = Color.white.opacity(0.58)
    var height: CGFloat = 40
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(font)
                .foregroundStyle(color)
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .contentShape(.rect)
        }
        .buttonStyle(LiftButtonStyle())
    }
}
