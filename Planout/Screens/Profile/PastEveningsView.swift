//
//  PastEveningsView.swift
//  Planout
//

import SwiftData
import SwiftUI

struct PastEveningsRoute: Hashable {
    let ownerID: String
}

struct PastEveningsView: View {
    @Environment(PlanLibrary.self) private var library
    @Query private var plans: [SavedPlan]

    init(ownerID: String) {
        _plans = Query(
            filter: #Predicate<SavedPlan> { $0.ownerID == ownerID },
            sort: \SavedPlan.createdAt,
            order: .reverse
        )
    }

    var body: some View {
        let evenings = ProfileStats(plans: plans).evenings

        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                ForEach(Self.months(of: evenings), id: \.start) { month in
                    ProfileSection(title: "\(month.start.formatted(.dateTime.month(.wide).year()))") {
                        ProfileListCard {
                            ForEach(Array(month.evenings.enumerated()), id: \.element.id) { index, plan in
                                if index > 0 { ProfileRowDivider() }
                                HistoryRow(plan: plan)
                                    .contextMenu {
                                        Button("Remove from history", systemImage: "trash", role: .destructive) {
                                            withAnimation(Theme.Motion.standard) { library.removeFromHistory(plan) }
                                        }
                                    }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, Theme.Metric.screenPadH)
            .padding(.top, 12)
            .padding(.bottom, Theme.Metric.tabBarClearance)
        }
        .scrollIndicators(.hidden)
        .eveningBackdrop()
        .navigationTitle("Your past evenings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
    }

    private struct Month {
        let start: Date
        var evenings: [SavedPlan]
    }

    private static func months(of evenings: [SavedPlan], calendar: Calendar = .current) -> [Month] {
        var result: [Month] = []
        for plan in evenings {
            let date = plan.acceptedAt ?? plan.createdAt
            let start = calendar.dateInterval(of: .month, for: date)?.start ?? date
            if result.last?.start == start {
                result[result.count - 1].evenings.append(plan)
            } else {
                result.append(Month(start: start, evenings: [plan]))
            }
        }
        return result
    }
}
