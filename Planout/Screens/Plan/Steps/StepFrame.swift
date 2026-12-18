//
//  StepFrame.swift
//  Planout
//

import SwiftUI

struct StepFrame<Content: View>: View {
    @Environment(AppRouter.self) private var router
    let step: Screen
    var canSkip = false
    @ViewBuilder var content: Content

    private var isFirst: Bool { step == router.flowSteps.first }
    private var closesFlow: Bool { isFirst && !router.returnsToSummary }

    var body: some View {
        FlowScreen {
            FlowTopBar(
                leading: closesFlow ? Icons.close : Icons.arrowLeft,
                leadingLabel: closesFlow ? "Stop planning" : "Back",
                step: router.stepNumber(of: step),
                total: router.flowSteps.count,
                onSkip: canSkip && !router.returnsToSummary ? { router.advance(from: step) } : nil,
                onClose: closesFlow ? nil : { router.stopPlanning() }
            ) {
                closesFlow ? router.stopPlanning() : router.back()
            }
            content
        }
    }
}

extension AppRouter {
    func kicker(for step: Screen) -> LocalizedStringResource {
        "Step \(stepNumber(of: step)) of \(flowSteps.count)"
    }
}
