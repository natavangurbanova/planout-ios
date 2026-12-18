//
//  RangeStep.swift
//  Planout
//

import SwiftUI

struct RangeStep: View {
    @Environment(AppRouter.self) private var router
    @Environment(LocationStore.self) private var locations
    @State private var isChoosingLocation = false

    var body: some View {
        StepFrame(step: .range, canSkip: true) {
            StepHeader(kicker: router.kicker(for: .range), title: "How far will you go?")
                .padding(.top, 30)
                .padding(.bottom, 20)

            if let location = locations.selected {
                RangeMap(location: location, range: router.draft.range ?? .ride) { isChoosingLocation = true }
                    .frame(minHeight: 110, maxHeight: 190)
                    .padding(.bottom, 10)
                AreaBar(location: location) { isChoosingLocation = true }
                    .padding(.bottom, 16)
            } else {
                SecondaryButton(title: "Choose a place", icon: Icons.pin) { isChoosingLocation = true }
                    .padding(.bottom, 16)
            }

            VStack(spacing: 10) {
                ForEach(PlanRange.allCases) { range in
                    OptionRow(icon: range.icon, title: range.label, detail: range.note, isSelected: router.draft.range == range) {
                        router.update { $0.range = range }
                        router.advance(from: .range, after: true)
                    }
                }
            }

            Spacer(minLength: 12)
            HintText(text: "Tap one to continue")
        }
        .sheet(isPresented: $isChoosingLocation) {
            AreaMapPicker(start: locations.selected) { area in
                locations.select(area)
                isChoosingLocation = false
            }
        }
    }
}
