//
//  Shimmer.swift
//  Planout
//

import SwiftUI

struct Shimmer: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .overlay {
                GeometryReader { proxy in
                    let width = proxy.size.width
                    LinearGradient(
                        colors: [.clear, Color.white.opacity(0.13), .clear],
                        startPoint: .leading, endPoint: .trailing
                    )
                    .frame(width: max(width * 0.6, 120))
                    .offset(x: -max(width * 0.6, 120) + phase * (width + max(width * 0.6, 120)))
                }
                .mask(content)
                .allowsHitTesting(false)
                .opacity(reduceMotion ? 0 : 1)
            }
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.linear(duration: 1.4).repeatForever(autoreverses: false)) { phase = 1 }
            }
            .accessibilityElement()
            .accessibilityLabel(Text("Loading"))
    }
}

struct SkeletonBlock: View {
    var width: CGFloat? = nil
    var height: CGFloat
    var radius: CGFloat = 6

    var body: some View {
        RoundedRectangle(cornerRadius: radius)
            .fill(Color.white.opacity(0.07))
            .frame(width: width, height: height)
    }
}

extension View {
    func shimmer() -> some View {
        modifier(Shimmer())
    }
}
