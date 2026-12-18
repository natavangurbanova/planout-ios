//
//  Glass.swift
//  Planout
//

import SwiftUI

struct GlassSurface<S: Shape>: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let shape: S
    var tint: Color?

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background {
                    ZStack {
                        shape.fill(Theme.Palette.dusk)
                        if let tint { shape.fill(tint) }
                        shape.stroke(Theme.Surface.glassStroke, lineWidth: 1)
                    }
                }
        } else {
            content.glassEffect(tint.map { Glass.regular.tint($0) } ?? .regular, in: shape)
        }
    }
}

extension View {
    func selectionRing<S: Shape>(_ isSelected: Bool, in shape: S) -> some View {
        overlay {
            shape.stroke(isSelected ? Theme.Surface.selectedStroke : .clear, lineWidth: 1)
        }
    }

    func glassSurface<S: Shape>(in shape: S, tint: Color? = nil) -> some View {
        modifier(GlassSurface(shape: shape, tint: tint))
    }
}

struct GlassButtonStyle<S: Shape>: ButtonStyle {
    let shape: S
    var tint: Color?
    var swell: CGFloat

    init(in shape: S, tint: Color? = nil, swell: CGFloat = 1.06) {
        self.shape = shape
        self.tint = tint
        self.swell = swell
    }

    func makeBody(configuration: Configuration) -> some View {
        GlassButtonBody(configuration: configuration, shape: shape, tint: tint, swell: swell)
    }
}

private struct GlassButtonBody<S: Shape>: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled
    let configuration: ButtonStyleConfiguration
    let shape: S
    let tint: Color?
    let swell: CGFloat

    var body: some View {
        let pressed = configuration.isPressed
        configuration.label
            .overlay {
                shape
                    .fill(
                        RadialGradient(
                            colors: [Color.white.opacity(0.22), Color.white.opacity(0.04)],
                            center: .top, startRadius: 0, endRadius: 80
                        )
                    )
                    .opacity(pressed ? 1 : 0)
                    .allowsHitTesting(false)
            }
            .glassSurface(in: shape, tint: tint)
            .contentShape(shape)
            .scaleEffect(scale(pressed))
            .opacity(isEnabled ? 1 : 0.45)
            .animation(pressed ? Theme.Motion.press : Theme.Motion.liquid, value: pressed)
    }

    private func scale(_ pressed: Bool) -> CGFloat {
        guard pressed, !reduceMotion else { return 1 }
        return reduceTransparency ? 2 - swell - 0.01 : swell
    }
}

struct LiftButtonStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        LiftButtonBody(configuration: configuration, pressedScale: pressedScale)
    }
}

private struct LiftButtonBody: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let configuration: ButtonStyleConfiguration
    let pressedScale: CGFloat

    var body: some View {
        let pressed = configuration.isPressed
        configuration.label
            .scaleEffect(pressed && !reduceMotion ? pressedScale : 1)
            .opacity(pressed ? 0.86 : 1)
            .animation(pressed ? Theme.Motion.press : Theme.Motion.liquid, value: pressed)
    }
}

struct RowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Color.white.opacity(configuration.isPressed ? 0.06 : 0))
            .animation(Theme.Motion.quick, value: configuration.isPressed)
    }
}
