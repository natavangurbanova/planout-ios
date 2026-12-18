//
//  RootViewModel.swift
//  Planout
//

import Foundation

@Observable
@MainActor
final class RootViewModel {
    private var didRestore = false
    var sharedPlan: EveningPlan?
    var linkProblem: LocalizedStringResource?
    private let links = PlanLinkClient()

    func open(_ url: URL) async {
        guard let id = PlanLinkClient.id(in: url) else { return }
        do {
            sharedPlan = try await links.plan(id: id)
        } catch PlanLinkError.notFound {
            linkProblem = "This plan link has expired."
        } catch PlanLinkError.offline {
            linkProblem = "You're offline. Connect and open the link again."
        } catch {
            linkProblem = "We couldn't open this plan. Try again in a moment."
        }
    }

    func sharedPlan(on screen: Screen) -> EveningPlan? {
        requiresAccount(on: screen) ? sharedPlan : nil
    }

    func useSharedPlan(_ plan: EveningPlan, plans: PlanStore, router: AppRouter) {
        sharedPlan = nil
        plans.adopt(plan)
        router.openSharedPlan()
    }

    func syncAccount(
        session: SessionStore,
        router: AppRouter,
        plans: PlanStore,
        library: PlanLibrary,
        entitlements: EntitlementStore
    ) async {
        guard !session.isRestoring else { return }

        plans.setOwner(session.user?.id)

        if !didRestore {
            didRestore = true
            router.restore(isSignedIn: session.isSignedIn, hasPlan: plans.current != nil)
            if router.resumesDirectly, router.screen == .splash, let screen = router.consumeRestore() {
                router.go(screen)
            }
        }

        library.setOwner(session.user?.id)
        if session.user == nil {
            router.reset()
        } else if let profile = session.profile {
            router.applyDefaults(from: profile)
        }
        await entitlements.identify(session.user?.id)
    }

    func requiresAccount(on screen: Screen) -> Bool {
        switch screen {
        case .splash, .onboarding, .signin: false
        default: true
        }
    }

    func showsStarField(on screen: Screen) -> Bool {
        screen != .splash
    }
}
