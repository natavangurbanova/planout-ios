//
//  RootView.swift
//  Planout
//

import SwiftUI

struct RootView: View {
    @Environment(AppRouter.self) private var router
    @Environment(SessionStore.self) private var session
    @Environment(PlanLibrary.self) private var library
    @Environment(EntitlementStore.self) private var entitlements
    @Environment(PlanStore.self) private var plans
    @Environment(LocationStore.self) private var locations
    @Environment(LocationManager.self) private var locationManager
    @Environment(\.scenePhase) private var scenePhase
    @State private var model = RootViewModel()

    var body: some View {
        ZStack {
            Theme.Grad.app.ignoresSafeArea()

            if model.showsStarField(on: router.screen) {
                StarField().ignoresSafeArea()
            }

            screen
                .transition(.opacity)
        }
        .foregroundStyle(Theme.Ink.primary)
        .tint(Theme.Palette.accent)
        .task(id: "\(session.isRestoring)|\(session.user?.id ?? "")") {
            await model.syncAccount(
                session: session, router: router, plans: plans, library: library, entitlements: entitlements
            )
        }
        .onOpenURL { url in
            Task { await model.open(url) }
        }
        .sheet(item: Binding(
            get: { model.sharedPlan(on: router.screen) },
            set: { model.sharedPlan = $0 }
        )) { plan in
            SharedPlanSheet(plan: plan) {
                model.useSharedPlan(plan, plans: plans, router: router)
            }
        }
        .alert(
            model.linkProblem.map { Text($0) } ?? Text(verbatim: ""),
            isPresented: Binding(get: { model.linkProblem != nil }, set: { if !$0 { model.linkProblem = nil } })
        ) {
            Button("OK", role: .cancel) {}
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            router.markActive()
            guard phase == .active else { return }
            Task { await locations.refreshFromDevice(using: locationManager) }
        }
        .onChange(of: session.isSignedIn) { _, isSignedIn in
            if !isSignedIn && model.requiresAccount(on: router.screen) {
                router.go(.signin)
            }
        }
    }

    @ViewBuilder
    private var screen: some View {
        switch router.screen {
        case .splash:     SplashView()
        case .onboarding: OnboardingView()
        case .signin:     SignInView()
        case .home, .explore, .profile, .loading, .result, .summary,
             .when, .who, .mood, .kind, .ownWords, .spend, .range, .note:
            MainTabView()
        case .paywall:    PaywallScreen()
        }
    }
}

#Preview {
    RootView()
        .environment(AppRouter())
        .environment(SessionStore())
        .environment(PlanLibrary())
        .environment(EntitlementStore())
        .preferredColorScheme(.dark)
}
