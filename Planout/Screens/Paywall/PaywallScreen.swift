//
//  PaywallScreen.swift
//  Planout
//

import OSLog
import RevenueCat
import RevenueCatUI
import SwiftUI

struct PaywallScreen: View {
    @Environment(AppRouter.self) private var router
    @Environment(EntitlementStore.self) private var entitlements

    private let logger = Logger(subsystem: "com.natavangurbanova.Planout", category: "purchases")

    var body: some View {
        if PurchasesConfig.isConfigured {
            PaywallView(displayCloseButton: true)
                .onPurchaseCompleted { info in
                    entitlements.apply(info)
                    router.closePaywall(upgraded: entitlements.isPro)
                }
                .onRestoreCompleted { info in
                    entitlements.apply(info)
                    if entitlements.isPro { router.closePaywall(upgraded: true) }
                }
                .onPurchaseFailure { error in
                    logger.error("purchase failed: \(error.localizedDescription, privacy: .public)")
                }
                .onRestoreFailure { error in
                    logger.error("restore failed: \(error.localizedDescription, privacy: .public)")
                }
                .onRequestedDismissal {
                    router.closePaywall(upgraded: false)
                }
                .ignoresSafeArea(edges: .bottom)
                #if DEBUG
                .task { await entitlements.logConfiguration() }
                #endif
        } else {
            unavailable
        }
    }

    private var unavailable: some View {
        VStack(spacing: 18) {
            IconView(icon: Icons.crown, size: 28, color: Theme.Palette.accent, lineWidth: 1.4)
            Text("Planout Pro is on its way")
                .font(Typo.title3)
            Text("Upgrades aren't available in this build yet.")
                .font(Typo.callout)
                .foregroundStyle(Theme.Ink.secondary)
                .multilineTextAlignment(.center)
            SecondaryButton(title: "Back") { router.closePaywall(upgraded: false) }
                .padding(.horizontal, 80)
                .padding(.top, 6)
        }
        .padding(.horizontal, Theme.Metric.flowPadH)
    }
}
