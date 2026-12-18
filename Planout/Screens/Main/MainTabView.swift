//
//  MainTabView.swift
//  Planout
//

import SwiftUI

struct MainTabView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        TabView(selection: Binding(get: { router.tab }, set: { router.select($0) })) {
            Tab("Home", systemImage: "house", value: AppTab.home) {
                HomeView().appBackdrop()
            }
            Tab("Plan", systemImage: "wand.and.stars", value: AppTab.plan) {
                planStage
                    .appBackdrop()
                    .toolbar(router.planStage == .result ? .visible : .hidden, for: .tabBar)
                    .animation(Theme.Motion.standard, value: router.planStage)
            }
            Tab("Explore", systemImage: "safari", value: AppTab.explore) {
                ExploreView().appBackdrop()
            }
            Tab("Profile", systemImage: "person", value: AppTab.profile) {
                ProfileView().appBackdrop()
            }
        }
    }

    @ViewBuilder
    private var planStage: some View {
        switch router.planStage {
        case .loading: GeneratingView()
        case .result: ResultView()
        case .summary: PlanSummaryView()
        default: PlanFlowView()
        }
    }
}

extension View {
    fileprivate func appBackdrop() -> some View {
        eveningBackdrop()
    }

    func eveningBackdrop() -> some View {
        background {
            ZStack {
                Theme.Grad.app
                StarField()
            }
            .ignoresSafeArea()
        }
    }
}
