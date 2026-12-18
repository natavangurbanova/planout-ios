//
//  ReviewPrompt.swift
//  Planout
//

import StoreKit
import SwiftUI

struct ReviewPromptModifier: ViewModifier {
    @Environment(\.requestReview) private var requestReview
    @Environment(AppRouter.self) private var router
    @Environment(PlanLibrary.self) private var library
    @AppStorage("review.lastMilestone") private var lastMilestone = 0

    private static let milestones = [3, 10, 30]

    func body(content: Content) -> some View {
        content.onChange(of: router.showSignOff) { _, settled in
            guard settled else { return }
            let kept = library.keptEveningsCount()
            guard let milestone = Self.milestones.last(where: { $0 <= kept }),
                  milestone > lastMilestone
            else { return }

            lastMilestone = milestone
            Task {
                try? await Task.sleep(for: .seconds(1.2))
                requestReview()
            }
        }
    }
}

extension View {
    func promptsForReviewAtMilestones() -> some View {
        modifier(ReviewPromptModifier())
    }
}
