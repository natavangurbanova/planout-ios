//
//  ProfileViewModel.swift
//  Planout
//

import SwiftUI

@Observable
@MainActor
final class ProfileViewModel {

    struct Notice: Identifiable {
        let id = UUID()
        let title: LocalizedStringResource
        let message: LocalizedStringResource
    }

    var notice: Notice?
    var isEditingName = false
    var isConfirmingSignOut = false
    var isConfirmingDelete = false
    var isManagingSubscription = false
    var feedbackKind: FeedbackKind?
    var currency = CurrencyPreference.chosen {
        didSet { CurrencyPreference.chosen = currency }
    }
    private(set) var isDeleting = false

    func setDefaults(_ change: (UserProfile) -> Void, session: SessionStore, router: AppRouter) {
        session.updateProfile(change)
        guard let profile = session.profile else { return }
        router.applyDefaults(from: profile)
    }

    func deleteAccount(session: SessionStore, library: PlanLibrary) async {
        guard !isDeleting, let ownerID = session.user?.id else { return }
        isDeleting = true
        defer { isDeleting = false }

        library.deleteAll(ownerID: ownerID)
        await session.deleteAccount()
    }

    func membershipKicker(entitlements: EntitlementStore) -> LocalizedStringResource {
        entitlements.isPro ? "Planout Pro" : "Free plan"
    }

    func membershipTitle(_ stats: ProfileStats, entitlements: EntitlementStore) -> LocalizedStringResource {
        if entitlements.isPro { return "Up to 10 plans a day" }
        if PlanLibrary.freeLimit == Int.max { return "Unlimited plans (debug build)" }
        if stats.remainingFree == 0 { return "No free plans left" }
        return "\(stats.remainingFree) of \(PlanLibrary.freeLimit) free plans left"
    }

    func membershipDetail(_ stats: ProfileStats, entitlements: EntitlementStore) -> LocalizedStringResource? {
        guard case .pro(let subscription) = entitlements.status else {
            guard stats.remainingFree == 0 else { return nil }
            return "Upgrade to Pro for up to 10 plans a day"
        }
        guard let date = subscription.expirationDate?.formatted(.dateTime.day().month(.abbreviated)) else {
            return "Yours for good"
        }
        if subscription.isTrial { return "Trial ends \(date)" }
        return subscription.willRenew ? "Renews \(date)" : "Ends \(date)"
    }

    func providerTitle(for user: AuthenticatedUser) -> LocalizedStringResource {
        switch user.provider {
        case .apple: "Signed in with Apple"
        case .google: "Signed in with Google"
        }
    }

    func emailText(for user: AuthenticatedUser) -> Text? {
        guard let email = user.email else { return nil }
        if email.hasSuffix("privaterelay.appleid.com") { return Text("Private email") }
        return Text(verbatim: email)
    }
}
