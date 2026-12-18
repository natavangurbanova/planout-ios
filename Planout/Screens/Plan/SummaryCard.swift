//
//  SummaryCard.swift
//  Planout
//

import SwiftUI

struct SummaryChip: View {
    let item: SummaryItem
    var isChanged = false

    var body: some View {
        HStack(spacing: 6) {
            if let icon = item.icon {
                IconView(icon: icon, size: 13, color: Theme.Palette.accent, lineWidth: 1.7)
            }
            Text(verbatim: item.text)
                .font(item.isQuote ? Typo.serif(15).italic() : Typo.sans(13.5))
                .monospacedDigit()
                .lineLimit(4)
                .fixedSize(horizontal: false, vertical: true)
            if isChanged {
                Circle().fill(Theme.Palette.accentBright).frame(width: 6, height: 6)
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(minHeight: 34)
        .background(isChanged ? Theme.Palette.accent.opacity(0.16) : Color.white.opacity(0.06), in: .rect(cornerRadius: Theme.R.chip))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.R.chip)
                .stroke(isChanged ? Theme.Palette.accent : Color.white.opacity(0.10), lineWidth: 1)
        }
    }
}

struct SummaryCard: View {
    let draft: PlanDraft
    var changed: Set<String> = []
    var areaLine: String?
    var highlightsArea = false
    var onEdit: ((Screen) -> Void)?
    var onChangeArea: (() -> Void)?
    var onChangeTime: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            FlowLayout(spacing: 8) {
                ForEach(draft.summaryItems) { item in
                    if let onEdit {
                        Button { onEdit(item.step) } label: {
                            SummaryChip(item: item, isChanged: changed.contains(item.id))
                        }
                        .buttonStyle(LiftButtonStyle())
                    } else {
                        SummaryChip(item: item)
                    }
                }
            }

            if let areaLine {
                Rectangle()
                    .fill(Theme.Surface.hairline)
                    .frame(height: 1)
                    .padding(.top, 16)
                    .padding(.bottom, 8)

                footerRow(icon: Icons.pin, text: areaLine, highlighted: highlightsArea, action: onChangeArea)
                if !draft.nightIn || onChangeTime != nil {
                    footerRow(icon: Icons.clock, text: draft.timeLine, highlighted: false, action: onChangeTime)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.Grad.summary, in: .rect(cornerRadius: Theme.R.card))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.R.card).stroke(Theme.Palette.accent.opacity(0.28), lineWidth: 1)
        }
    }
}

extension SummaryCard {
    private func footerRow(icon: Icon, text: String, highlighted: Bool, action: (() -> Void)?) -> some View {
        HStack(spacing: 8) {
            IconView(icon: icon, size: 15, color: Theme.Palette.accent, lineWidth: 1.6)
            Text(verbatim: text)
                .font(Typo.footnote)
                .foregroundStyle(highlighted ? .white : Color.white.opacity(0.7))
                .frame(maxWidth: .infinity, alignment: .leading)
            if let action {
                Button(action: action) {
                    Text("Change")
                        .font(Typo.sans(13, .semibold))
                        .foregroundStyle(Theme.Palette.accentBright)
                        .frame(minHeight: 36)
                        .contentShape(.rect)
                }
                .buttonStyle(LiftButtonStyle())
            }
        }
        .padding(.horizontal, highlighted ? 8 : 0)
        .padding(.vertical, highlighted ? 2 : 0)
        .background(highlighted ? Theme.Palette.accentBright.opacity(0.10) : .clear, in: .rect(cornerRadius: Theme.R.chip))
        .padding(.horizontal, highlighted ? -8 : 0)
        .animation(Theme.Motion.standard, value: highlighted)
    }
}
