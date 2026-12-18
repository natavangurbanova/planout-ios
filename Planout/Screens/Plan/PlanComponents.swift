//
//  PlanComponents.swift
//  Planout
//

import SwiftUI

extension Theme.Grad {
    static let selected = LinearGradient(
        colors: [Theme.Palette.accent.opacity(0.22), Theme.Palette.plum.opacity(0.14)],
        startPoint: .init(x: 0.33, y: 0), endPoint: .init(x: 0.67, y: 1)
    )

    static let summary = LinearGradient(
        colors: [Theme.Palette.accent.opacity(0.10), Theme.Palette.plum.opacity(0.06)],
        startPoint: .init(x: 0.37, y: 0), endPoint: .init(x: 0.63, y: 1)
    )

    static let orb = RadialGradient(
        colors: [Theme.Palette.bloomCore, Theme.Palette.bloomMid, Theme.Palette.clay, Theme.Palette.plum],
        center: .init(x: 0.38, y: 0.32), startRadius: 0, endRadius: 60
    )
}

struct CircleIconButton: View {
    let icon: Icon
    var label: LocalizedStringResource
    var size: CGFloat = 44
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            IconView(icon: icon, size: 16, color: .white, lineWidth: 1.7)
                .frame(width: size, height: size)
        }
        .buttonStyle(GlassButtonStyle(in: .circle))
        .accessibilityLabel(Text(label))
    }
}

struct FlowProgress: View {
    let step: Int
    let total: Int
    var allDone = false

    var body: some View {
        HStack(spacing: 5) {
            ForEach(1...max(total, 1), id: \.self) { index in
                Capsule()
                    .fill(fill(for: index))
                    .frame(height: 4)
            }
        }
        .animation(Theme.Motion.standard, value: step)
        .accessibilityElement()
        .accessibilityLabel(allDone ? Text("All steps answered") : Text("Step \(step) of \(total)"))
    }

    private func fill(for index: Int) -> AnyShapeStyle {
        if allDone || index < step { return AnyShapeStyle(Theme.Palette.accent) }
        if index == step {
            return AnyShapeStyle(LinearGradient(
                colors: [Theme.Palette.accent, Theme.Palette.accentBright],
                startPoint: .leading, endPoint: .trailing
            ))
        }
        return AnyShapeStyle(Color.white.opacity(0.12))
    }
}

struct FlowTopBar: View {
    var leading: Icon = Icons.arrowLeft
    var leadingLabel: LocalizedStringResource = "Back"
    var step: Int?
    var total: Int = 6
    var allDone = false
    var onSkip: (() -> Void)?
    var onClose: (() -> Void)?
    let onLeading: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            CircleIconButton(icon: leading, label: leadingLabel, action: onLeading)

            if let step {
                FlowProgress(step: step, total: total, allDone: allDone)
            } else {
                Spacer()
            }

            if let onSkip {
                Button(action: onSkip) {
                    Text("Skip")
                        .font(Typo.subhead)
                        .foregroundStyle(Color.white.opacity(0.7))
                        .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                        .contentShape(.rect)
                }
                .buttonStyle(LiftButtonStyle())
            }

            if let onClose {
                CircleIconButton(icon: Icons.close, label: "Stop planning", action: onClose)
            } else if onSkip == nil {
                Color.clear.frame(width: 44, height: 44)
            }
        }
        .frame(height: 44)
    }
}

struct StepHeader: View {
    let kicker: LocalizedStringResource
    let title: LocalizedStringResource
    var subtitle: LocalizedStringResource?
    var kickerColor: Color = Theme.Palette.accent

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            KickerText(text: kicker, color: kickerColor)
            Text(title)
                .font(Typo.display)
                .tracking(Typo.Track.display)
                .lineSpacing(-3)
                .prettyWrap()
            if let subtitle {
                Text(subtitle)
                    .font(Typo.callout)
                    .foregroundStyle(Color.white.opacity(0.7))
                    .lineSpacing(3)
                    .prettyWrap()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SelectableSurface: ViewModifier {
    let isSelected: Bool
    let radius: CGFloat

    func body(content: Content) -> some View {
        content
            .background(
                isSelected ? AnyShapeStyle(Theme.Grad.selected) : AnyShapeStyle(Theme.Surface.optionFill),
                in: .rect(cornerRadius: radius)
            )
            .overlay {
                RoundedRectangle(cornerRadius: radius)
                    .stroke(isSelected ? Theme.Palette.accent : Theme.Surface.optionStroke, lineWidth: isSelected ? 1.5 : 1)
            }
            .shadow(color: Theme.Palette.wine.opacity(isSelected ? 0.30 : 0), radius: 15, y: 10)
    }
}

extension View {
    func selectable(_ isSelected: Bool, radius: CGFloat) -> some View {
        modifier(SelectableSurface(isSelected: isSelected, radius: radius))
    }
}

struct CheckDot: View {
    let isOn: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(isOn ? Theme.Palette.accent : .clear)
            Circle()
                .stroke(isOn ? Theme.Palette.accent : Color.white.opacity(0.22), lineWidth: 1.5)
            if isOn {
                IconView(icon: Icons.check, size: 12, color: .white, lineWidth: 2)
            }
        }
        .frame(width: 24, height: 24)
    }
}

struct ChoiceTile: View {
    let icon: Icon
    let label: LocalizedStringResource
    var detail: LocalizedStringResource?
    let isSelected: Bool
    var height: CGFloat = 112
    var showsCheck = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    IconView(icon: icon, size: 24, color: isSelected ? Theme.Palette.accentBright : Theme.Palette.accent, lineWidth: 1.5)
                    Spacer(minLength: 0)
                    if showsCheck && isSelected { CheckDot(isOn: true) }
                }
                Spacer(minLength: 0)
                Text(label)
                    .font(Typo.sans(height < 100 ? 14.5 : 16, .semibold))
                    .foregroundStyle(isSelected ? .white : Color.white.opacity(0.85))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if let detail {
                    Text(detail)
                        .font(Typo.caption)
                        .foregroundStyle(Color.white.opacity(0.5))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.top, 2)
                }
            }
            .padding(height < 100 ? 14 : 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: height)
            .selectable(isSelected, radius: height < 100 ? Theme.R.xl : Theme.R.card)
            .contentShape(.rect(cornerRadius: Theme.R.card))
        }
        .buttonStyle(LiftButtonStyle())
        .animation(Theme.Motion.standard, value: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct OptionRow<Trailing: View>: View {
    let icon: Icon
    let title: LocalizedStringResource
    var detail: LocalizedStringResource?
    let isSelected: Bool
    var iconTint: Color = Theme.Palette.accent
    let action: () -> Void
    @ViewBuilder var trailing: Trailing

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                IconView(icon: icon, size: 20, color: iconTint, lineWidth: 1.5)
                    .frame(width: 40, height: 40)
                    .background(iconTint.opacity(0.13), in: .rect(cornerRadius: Theme.R.chip))

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(Typo.body)
                        .tracking(Typo.Track.body)
                    if let detail {
                        Text(detail)
                            .font(Typo.footnote)
                            .foregroundStyle(Color.white.opacity(0.7))
                            .lineSpacing(2)
                            .prettyWrap()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                trailing
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(minHeight: 74)
            .selectable(isSelected, radius: Theme.R.xl)
            .contentShape(.rect(cornerRadius: Theme.R.xl))
        }
        .buttonStyle(LiftButtonStyle())
        .animation(Theme.Motion.standard, value: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

extension OptionRow where Trailing == EmptyView {
    init(
        icon: Icon, title: LocalizedStringResource, detail: LocalizedStringResource? = nil,
        isSelected: Bool, iconTint: Color = Theme.Palette.accent, action: @escaping () -> Void
    ) {
        self.init(icon: icon, title: title, detail: detail, isSelected: isSelected, iconTint: iconTint, action: action) {
            EmptyView()
        }
    }
}

struct VibeChip: View {
    let label: Text
    var icon: Icon?
    let isSelected: Bool
    var height: CGFloat = 36
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon {
                    IconView(icon: icon, size: 14, color: isSelected ? Theme.Palette.accentBright : Theme.Palette.accent, lineWidth: 1.6)
                }
                label
                    .font(Typo.footnote)
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? Theme.Palette.accentBright : Color.white.opacity(0.7))
            .padding(.horizontal, 14)
            .frame(height: height)
            .background(isSelected ? Theme.Surface.selectedFill : Theme.Surface.optionFill, in: .capsule)
            .overlay {
                Capsule().stroke(isSelected ? Theme.Palette.accent : Theme.Surface.optionStroke, lineWidth: 1)
            }
            .contentShape(.capsule)
        }
        .buttonStyle(LiftButtonStyle())
        .animation(Theme.Motion.quick, value: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews, width: proposal.width ?? .infinity)
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = size(of: subviews[index], width: bounds.width)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private func size(of subview: LayoutSubview, width: CGFloat) -> CGSize {
        let ideal = subview.sizeThatFits(.unspecified)
        guard width.isFinite, ideal.width > width else { return ideal }
        return subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = [Row()]
        for index in subviews.indices {
            let size = size(of: subviews[index], width: width)
            let needed = rows[rows.count - 1].indices.isEmpty ? size.width : rows[rows.count - 1].width + spacing + size.width
            if needed > width, !rows[rows.count - 1].indices.isEmpty {
                rows.append(Row())
            }
            var row = rows[rows.count - 1]
            row.width = row.indices.isEmpty ? size.width : row.width + spacing + size.width
            row.height = max(row.height, size.height)
            row.indices.append(index)
            rows[rows.count - 1] = row
        }
        return rows
    }
}

struct PlanTextBox: View {
    @Binding var text: String
    let prompt: LocalizedStringResource
    let font: Font
    let lines: Int
    var focused: FocusState<Bool>.Binding

    var body: some View {
        TextField(text: $text, prompt: Text(prompt).foregroundStyle(Color.white.opacity(0.45)), axis: .vertical) {
            Text(prompt)
        }
        .font(font)
        .lineSpacing(3)
        .lineLimit(lines, reservesSpace: true)
        .submitLabel(.done)
        .focused(focused)
        .onChange(of: text) { _, new in
            guard new.contains("\n") else { return }
            text = new.replacingOccurrences(of: "\n", with: "")
            focused.wrappedValue = false
        }
    }
}

extension View {
    func dismissesKeyboard(_ dismiss: @escaping () -> Void) -> some View {
        background {
            Color.clear
                .contentShape(.rect)
                .onTapGesture(perform: dismiss)
                .ignoresSafeArea()
        }
        .scrollDismissesKeyboard(.interactively)
    }
}

struct InfoNote: View {
    var icon: Icon = Icons.pin
    var tint: Color = Theme.Palette.accent
    var fill: Color = Color.white.opacity(0.04)
    var stroke: Color = Color.white.opacity(0.08)
    let text: Text

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            IconView(icon: icon, size: 15, color: tint, lineWidth: 1.6)
                .padding(.top, 1)
            text
                .font(Typo.footnote)
                .foregroundStyle(Color.white.opacity(0.7))
                .lineSpacing(2)
                .prettyWrap()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(fill, in: .rect(cornerRadius: Theme.R.md))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.R.md).stroke(stroke, lineWidth: 1)
        }
    }
}

struct HintText: View {
    let text: LocalizedStringResource

    var body: some View {
        Text(text)
            .font(Typo.caption)
            .foregroundStyle(Color.white.opacity(0.45))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }
}

struct LinkText: View {
    let title: LocalizedStringResource
    var color: Color = Color.white.opacity(0.7)
    let action: () -> Void

    var body: some View {
        PlainTextButton(title: title, font: Typo.subhead, color: color, height: 44, action: action)
    }
}

struct SoftCard<Content: View>: View {
    var radius: CGFloat = Theme.R.card
    var padding: EdgeInsets = EdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16)
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.Grad.glass, in: .rect(cornerRadius: radius))
            .overlay {
                RoundedRectangle(cornerRadius: radius).stroke(Color.white.opacity(0.09), lineWidth: 1)
            }
    }
}

struct SheetHeader: View {
    var kicker: LocalizedStringResource?
    let title: Text
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                if let kicker { KickerText(text: kicker) }
                title
                    .font(Typo.title3)
                    .prettyWrap()
            }
            Spacer(minLength: 12)
            CircleIconButton(icon: Icons.close, label: "Close", size: 40, action: onClose)
        }
    }
}

extension View {
    func planSheet() -> some View {
        self
            .foregroundStyle(.white)
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(38)
            .presentationBackground(Theme.Palette.dusk.opacity(0.94))
    }
}

struct FlowScreen<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
        }
        .padding(.horizontal, Theme.Metric.flowPadH)
        .padding(.top, 12)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(alignment: .top) { FlowGlow() }
    }
}

struct FlowGlow: View {
    var body: some View {
        ZStack {
            RadialGlow(color: Theme.Palette.clay, opacity: 0.30, diameter: 560, falloff: 0.7)
                .offset(x: -100, y: -260)
            RadialGlow(color: Theme.Palette.lilac, opacity: 0.16, diameter: 460, falloff: 0.7)
                .offset(x: 180, y: -220)
        }
        .frame(maxWidth: .infinity)
        .allowsHitTesting(false)
    }
}
