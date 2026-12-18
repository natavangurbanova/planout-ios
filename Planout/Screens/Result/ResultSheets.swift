//
//  ResultSheets.swift
//  Planout
//

import SwiftUI

struct SwapSheet: View {
    @Environment(PlanStore.self) private var plans
    @Environment(LocationStore.self) private var locations
    @Environment(\.dismiss) private var dismiss
    @State private var model: SwapViewModel

    init(step: PlanStep) {
        _model = State(initialValue: SwapViewModel(step: step))
    }

    private var step: PlanStep { model.step }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SheetHeader(
                kicker: "Swap · \(step.timeText) \(String(localized: step.activity.shortLabel).lowercased())",
                title: Text("Instead of \(step.title)")
            ) { dismiss() }
            .padding(.top, 22)

            HStack(spacing: 6) {
                ForEach(SwapViewModel.Order.allCases) { item in
                    VibeChip(label: Text(item.label), isSelected: model.order == item, height: 32) {
                        withAnimation(Theme.Motion.standard) { model.order = item }
                    }
                }
            }

            ScrollView {
                VStack(spacing: 10) {
                    if model.isLoading {
                        ForEach(0..<3, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: Theme.R.xl)
                                .fill(Theme.Surface.optionFill)
                                .frame(height: 76)
                        }
                    } else if model.options.isEmpty {
                        Text(plans.swapMessage ?? "Nothing else fits nearby right now.")
                            .font(Typo.footnote)
                            .foregroundStyle(Color.white.opacity(0.6))
                            .frame(maxWidth: .infinity)
                            .padding(.top, 20)
                    } else {
                        ForEach(model.sorted) { venue in
                            option(venue)
                        }
                    }
                }
            }
            .scrollIndicators(.hidden)

            HStack {
                Text("Times stay the same")
                Spacer()
                Text("Check the place before you go")
            }
            .font(Typo.caption)
            .foregroundStyle(Color.white.opacity(0.45))
            .padding(.horizontal, 2)

            PrimaryButton(title: "Use this instead", height: 54) {
                if model.confirm(plans: plans, location: locations.selected) { dismiss() }
            }
            .disabled(!model.canConfirm)
            .opacity(model.canConfirm ? 1 : 0.38)
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 12)
        .presentationDetents([.large])
        .planSheet()
        .task { await model.load(plans: plans, location: locations.selected) }
    }

    private func option(_ venue: Venue) -> some View {
        let isOn = model.chosen?.id == venue.id
        return Button { model.chosen = venue } label: {
            HStack(alignment: .top, spacing: 12) {
                PlaceThumb(category: venue.category, size: 52)
                VStack(alignment: .leading, spacing: 5) {
                    Text(verbatim: venue.name)
                        .font(Typo.sans(15, .semibold))
                        .prettyWrap()
                    Text(verbatim: model.meta(for: venue))
                        .font(Typo.caption)
                        .foregroundStyle(Color.white.opacity(0.45))
                    Text(String(localized: venue.category.suggestion(mood: plans.current?.mood ?? .relaxed)))
                        .font(Typo.footnote)
                        .foregroundStyle(Color.white.opacity(0.7))
                        .lineLimit(2)
                        .prettyWrap()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(12)
            .selectable(isOn, radius: Theme.R.xl)
            .contentShape(.rect(cornerRadius: Theme.R.xl))
        }
        .buttonStyle(LiftButtonStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

struct AdjustSheet: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @Environment(LocationStore.self) private var locations
    @State private var isChoosingLocation = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SheetHeader(title: Text("Adjust your evening")) { dismiss() }
                .padding(.top, 22)

            Text("Change anything — we'll rebuild around it.")
                .font(Typo.subhead)
                .foregroundStyle(Color.white.opacity(0.7))
                .padding(.top, -8)

            SummaryCard(
                draft: router.draft,
                areaLine: String(localized: "Near \(locations.selected?.name ?? String(localized: "your location"))"),
                onEdit: { step in
                    dismiss()
                    router.edit(step)
                },
                onChangeArea: { isChoosingLocation = true }
            )

            FreePlansLine(usesOne: true)
                .padding(.horizontal, 2)

            PrimaryButton(title: "Rebuild my evening", icon: Icons.refresh, height: 54) {
                dismiss()
                router.tryAnotherPlan()
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 12)
        .presentationDetents([.medium, .large])
        .planSheet()
        .sheet(isPresented: $isChoosingLocation) { LocationPickerSheet() }
    }
}
