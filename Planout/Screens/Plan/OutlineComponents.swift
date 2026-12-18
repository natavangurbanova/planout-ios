//
//  OutlineComponents.swift
//  Planout
//

import SwiftUI

struct OutlineStrip: View {
    let outline: EveningBlueprint

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(Array(outline.slots.enumerated()), id: \.element.id) { index, slot in
                VStack(spacing: 6) {
                    HStack(spacing: 0) {
                        connector(isVisible: index > 0)
                        IconView(icon: slot.role.icon, size: 15, color: Theme.Palette.accentBright, lineWidth: 1.6)
                            .frame(width: 32, height: 32)
                            .background(Theme.Palette.accent.opacity(0.16), in: .circle)
                        connector(isVisible: index < outline.slots.count - 1)
                    }
                    Text(slot.role.label)
                        .font(Typo.sans(12, .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(verbatim: slot.start.formatted(date: .omitted, time: .shortened))
                        .font(Typo.caption2)
                        .monospacedDigit()
                        .foregroundStyle(Color.white.opacity(0.5))
                }
                .frame(maxWidth: .infinity)
                .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
        }
        .animation(Theme.Motion.standard, value: outline)
        .accessibilityElement(children: .combine)
    }

    private func connector(isVisible: Bool) -> some View {
        Rectangle()
            .fill(Theme.Palette.accent.opacity(isVisible ? 0.35 : 0))
            .frame(height: 1.5)
    }
}

struct LengthPicker: View {
    let selection: EveningLength
    let onSelect: (EveningLength) -> Void

    var body: some View {
        HStack(spacing: 8) {
            ForEach(EveningLength.allCases) { length in
                let isOn = length == selection
                Button { onSelect(length) } label: {
                    VStack(spacing: 2) {
                        Text(verbatim: "\(length.stops)")
                            .font(Typo.serif(22))
                            .foregroundStyle(isOn ? .white : Theme.Palette.accentBright)
                        Text(length.label)
                            .font(Typo.sans(12.5, .semibold))
                            .foregroundStyle(isOn ? .white : Color.white.opacity(0.7))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 62)
                    .background(isOn ? Theme.Palette.accent.opacity(0.30) : Color.white.opacity(0.05), in: .rect(cornerRadius: Theme.R.chip))
                    .overlay {
                        RoundedRectangle(cornerRadius: Theme.R.chip)
                            .stroke(isOn ? Theme.Palette.accentBright.opacity(0.8) : Color.white.opacity(0.10), lineWidth: isOn ? 1.5 : 1)
                    }
                    .contentShape(.rect(cornerRadius: Theme.R.chip))
                }
                .buttonStyle(LiftButtonStyle())
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .animation(Theme.Motion.quick, value: selection)
    }
}

struct OutlineEditor: View {
    let outline: EveningBlueprint
    let onReplace: (Int, StopRole) -> Void
    let onRemove: (Int) -> Void
    let onAdd: (StopRole) -> Void
    let onEditTime: (Int) -> Void

    private var roles: [StopRole] { outline.slots.map(\.role) }
    private var unused: [StopRole] { StopRole.allCases.filter { !roles.contains($0) } }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(outline.slots.enumerated()), id: \.element.id) { index, slot in
                row(slot, at: index)
                    .transition(.opacity)
                if index < outline.slots.count - 1 {
                    Rectangle()
                        .fill(Theme.Palette.accent.opacity(0.35))
                        .frame(width: 1.5, height: 12)
                        .padding(.leading, 19)
                }
            }

            if roles.count < PlanDraft.maxStops {
                Menu {
                    ForEach(unused) { role in
                        Button { onAdd(role) } label: { Text(role.label) }
                    }
                } label: {
                    HStack(spacing: 8) {
                        IconView(icon: Icons.plus, size: 13, color: Theme.Palette.accentBright, lineWidth: 1.8)
                        Text("Add a stop")
                            .font(Typo.sans(13.5, .semibold))
                            .foregroundStyle(Theme.Palette.accentBright)
                    }
                    .frame(minHeight: 40)
                    .contentShape(.rect)
                }
                .padding(.leading, 13)
                .padding(.top, 8)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, roles.count < PlanDraft.maxStops ? 6 : 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.Grad.summary, in: .rect(cornerRadius: Theme.R.card))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.R.card).stroke(Theme.Palette.accent.opacity(0.28), lineWidth: 1)
        }
        .animation(Theme.Motion.standard, value: outline)
    }

    private func row(_ slot: BlueprintSlot, at index: Int) -> some View {
        HStack(spacing: 10) {
            stopMenu(slot, at: index)
            Button { onEditTime(index) } label: {
                HStack(spacing: 5) {
                    IconView(icon: Icons.clock, size: 12, color: Theme.Palette.accentBright, lineWidth: 1.7)
                    Text(verbatim: slot.start.formatted(date: .omitted, time: .shortened))
                        .font(Typo.sans(13.5, .semibold))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 10)
                .frame(height: 32)
                .background(Color.white.opacity(0.07), in: .capsule)
                .overlay { Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1) }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(LiftButtonStyle())
            .accessibilityLabel(Text("Time for \(Text(slot.role.label)), \(slot.start.formatted(date: .omitted, time: .shortened))"))
            .accessibilityHint("Change when this stop starts")
        }
    }

    private func stopMenu(_ slot: BlueprintSlot, at index: Int) -> some View {
        Menu {
            ForEach(unused) { role in
                Button { onReplace(index, role) } label: { Text(role.label) }
            }
            if roles.count > 1 {
                Divider()
                Button("Remove this stop", systemImage: "trash", role: .destructive) { onRemove(index) }
            }
        } label: {
            HStack(spacing: 14) {
                IconView(icon: slot.role.icon, size: 18, color: Theme.Palette.accentBright, lineWidth: 1.6)
                    .frame(width: 40, height: 40)
                    .background(Theme.Palette.accent.opacity(0.16), in: .circle)
                Text(slot.role.label)
                    .font(Typo.serif(19))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.35))
                Spacer(minLength: 0)
            }
            .contentShape(.rect)
        }
        .accessibilityHint("Change or remove this stop")
    }
}
