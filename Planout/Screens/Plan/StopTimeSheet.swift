//
//  StopTimeSheet.swift
//  Planout
//

import SwiftUI

struct StopTimeChoice: Identifiable {
    let slot: BlueprintSlot
    let range: ClosedRange<Date>

    var id: StopRole { slot.role }
}

struct StopTimeSheet: View {
    @Environment(\.dismiss) private var dismiss
    let stop: StopTimeChoice
    let onDone: (Date) -> Void
    @State private var time = Date.now

    private var picked: Binding<Date> {
        Binding(get: { time }, set: { time = EveningDay.place($0, in: stop.range) })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            SheetHeader(kicker: "Move this stop", title: Text(stop.slot.role.label)) { dismiss() }
                .padding(.top, 22)

            DatePicker("", selection: picked, in: stop.range, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .frame(maxWidth: .infinity)
                .frame(height: 150)
                .clipped()

            Text("Stops after this one move along with it.")
                .font(Typo.caption)
                .foregroundStyle(Color.white.opacity(0.45))

            PrimaryButton(title: "Done", height: 54) {
                onDone(time)
                dismiss()
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 12)
        .presentationDetents([.height(380)])
        .planSheet()
        .onAppear { time = stop.slot.start }
    }
}
