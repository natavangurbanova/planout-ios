//
//  FreePlansLine.swift
//  Planout
//

import SwiftUI

struct FreePlansLine: View {
    @Environment(PlanLibrary.self) private var library
    @Environment(EntitlementStore.self) private var entitlements
    var usesOne = false

    var body: some View {
        if let text {
            HStack(spacing: 6) {
                Circle()
                    .fill(remaining > 0 ? Theme.Palette.sage : Theme.Palette.accentBright)
                    .frame(width: 6, height: 6)
                Text(text)
                    .font(Typo.caption)
                    .foregroundStyle(Color.white.opacity(0.45))
            }
        }
    }

    private var remaining: Int { library.remainingFreePlans() }

    private var text: LocalizedStringResource? {
        guard !entitlements.isPro, PlanLibrary.freeLimit != Int.max else { return nil }
        if remaining == 0 { return "No free plans left · upgrade to Pro" }
        if usesOne { return remaining == 1 ? "Uses your last free plan" : "Uses 1 of your \(remaining) free plans" }
        return remaining == 1 ? "1 free plan left" : "\(remaining) free plans left"
    }
}
