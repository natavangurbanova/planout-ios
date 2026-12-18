//
//  EveningTimeSheet.swift
//  Planout
//

import SwiftUI

struct EveningTimeSheet: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var model: EveningTimeViewModel
    var onDone: (() -> Void)?

    init(draft: PlanDraft, onDone: (() -> Void)? = nil) {
        _model = State(initialValue: EveningTimeViewModel(draft: draft))
        self.onDone = onDone
    }

    private var pickedDays: Binding<Set<DateComponents>> {
        Binding(
            get: { model.pickedDays },
            set: { days in withAnimation(.smooth(duration: 0.25)) { model.pickDays(days) } }
        )
    }

    private func chooseDay(_ offset: Int) {
        withAnimation(.smooth(duration: 0.25)) { model.chooseDay(offset) }
    }

    var body: some View {
        @Bindable var model = model
        VStack(alignment: .leading, spacing: 18) {
            SheetHeader(kicker: "Plan ahead", title: Text("When's the evening?")) { dismiss() }
                .padding(.top, 22)

            HStack(spacing: 8) {
                VibeChip(label: Text("Tonight"), isSelected: model.dayOffset == 0) { chooseDay(0) }
                VibeChip(label: Text("Tomorrow"), isSelected: model.dayOffset == 1) { chooseDay(1) }
                VibeChip(label: Text(verbatim: model.dateChipLabel), isSelected: model.dayOffset >= 2) {
                    model.isPickingDate = true
                }
            }

            VStack(spacing: 0) {
                timeRow("Start", selection: $model.pickedStart, range: model.startRange)
                Rectangle().fill(Theme.Surface.hairline).frame(height: 1)
                Toggle(isOn: $model.hasEnd.animation(.smooth(duration: 0.3))) {
                    Text("Set an end time")
                        .font(Typo.sans(15, .semibold))
                }
                .tint(Theme.Palette.accent)
                .padding(.vertical, 12)
                if model.hasEnd {
                    Rectangle().fill(Theme.Surface.hairline).frame(height: 1)
                    timeRow("End by", selection: $model.pickedEnd, range: model.endRange)
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, 16)
            .background(Color.white.opacity(0.045), in: .rect(cornerRadius: Theme.R.xl))
            .overlay { RoundedRectangle(cornerRadius: Theme.R.xl).stroke(Color.white.opacity(0.10), lineWidth: 1) }

            Text(model.hasEnd ? "We'll fit the stops between these times." : "We'll plan as many stops as the evening has room for.")
                .font(Typo.caption)
                .foregroundStyle(Color.white.opacity(0.45))

            PrimaryButton(title: "Done", height: 54) {
                router.update { model.apply(to: &$0) }
                dismiss()
                onDone?()
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 12)
        .presentationDetents([.height(model.hasEnd ? 460 : 400)])
        .animation(.smooth(duration: 0.3), value: model.hasEnd)
        .planSheet()
        .sheet(isPresented: $model.isPickingDate) { datePicker }
    }

    private var datePicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            SheetHeader(title: Text("Pick a date")) { model.isPickingDate = false }
                .padding(.top, 22)
            MultiDatePicker("", selection: pickedDays, in: model.otherDays)
                .labelsHidden()
                .tint(Theme.Palette.accent)
        }
        .padding(.horizontal, 22)
        .presentationDetents([.height(540)])
        .planSheet()
    }

    private func timeRow(_ title: LocalizedStringResource, selection: Binding<Date>, range: ClosedRange<Date>) -> some View {
        HStack {
            Text(title)
                .font(Typo.sans(15, .semibold))
            Spacer()
            DatePicker("", selection: selection, in: range, displayedComponents: .hourAndMinute)
                .labelsHidden()
                .tint(Theme.Palette.accent)
        }
        .padding(.vertical, 8)
    }
}
