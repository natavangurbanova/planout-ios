//
//  ResultView.swift
//  Planout
//

import MapKit
import SwiftUI

struct ResultView: View {
    @Environment(AppRouter.self) private var router
    @Environment(PlanStore.self) private var plans
    @Environment(PlanLibrary.self) private var library
    @Environment(LocationStore.self) private var locations
    @Environment(\.displayScale) private var displayScale
    @State private var model = ResultViewModel()

    var body: some View {
        if let plan = plans.current {
            content(plan)
        } else {
            empty
        }
    }

    private func content(_ plan: EveningPlan) -> some View {
        @Bindable var model = model
        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    if router.accepted {
                        CircleIconButton(icon: Icons.close, label: "Close") { router.go(.home) }
                    } else {
                        CircleIconButton(icon: Icons.arrowLeft, label: "Back to answers") { router.reviewPlan() }
                    }
                    Spacer()
                    topActions(plan)
                }

                headline(plan)
                    .padding(.top, 22)
                    .padding(.bottom, 18)
                    .padding(.horizontal, 2)

                if !plan.venues.isEmpty {
                    RouteMap(plan: plan, routes: model.routes)
                        .padding(.bottom, 14)
                }
                if !plan.reassurances.isEmpty {
                    Reassurances(lines: plan.reassurances)
                        .padding(.bottom, 20)
                }

                ForEach(plan.steps) { step in
                    if let walk = plan.walkLine(before: step) {
                        WalkLink(text: walk)
                    }
                    StopCard(
                        step: step,
                        number: plan.number(of: step),
                        plan: plan,
                        scene: step.role?.isFree == true ? nil : step.venue.flatMap { model.scenes[$0.id] },
                        directionsFor: $model.directionsFor,
                        onSwap: { model.swapping = step },
                        onUseBackup: { backup in
                            withAnimation(Theme.Motion.standard) {
                                plans.replace(step, with: backup, location: locations.selected)
                            }
                        },
                        onReport: { model.reportingVenue = $0 },
                        onPlaceCard: { venue in Task { await model.showPlaceCard(for: venue) } }
                    )
                }

                if plan.totalEstimate != nil {
                    BudgetCard(plan: plan)
                        .padding(.top, 18)
                }

                Text("Times and costs are estimates. Check each place before you go.")
                    .font(Typo.caption)
                    .foregroundStyle(Theme.Ink.quaternary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 16)

                actions(plan)
                    .padding(.top, 22)
            }
            .padding(.horizontal, Theme.Metric.screenPadH)
            .padding(.top, 12)
            .padding(.bottom, Theme.Metric.tabBarClearance)
        }
        .scrollIndicators(.hidden)
        .background(alignment: .top) { FlowGlow() }
        .overlay {
            if plans.isGenerating {
                ZStack {
                    Theme.Palette.ink.opacity(0.5).ignoresSafeArea()
                    ProgressView().tint(.white)
                }
            }
        }
        .sheet(item: $model.swapping) { step in
            SwapSheet(step: step)
        }
        .sheet(isPresented: $model.isAdjusting) {
            AdjustSheet()
        }
        .sheet(item: $model.reportingVenue) { venue in
            FeedbackSheet(
                kind: .problem,
                senderName: nil,
                accountEmail: nil,
                prefilled: model.reportMessage(for: venue)
            )
        }
        .mapItemDetailSheet(item: $model.placeCard)
        .task(id: plan) { model.renderShareImage(for: plan, scale: displayScale) }
        .task(id: plan.linkKey) { await model.prepareLink(for: plan) }
        .task(id: plan.venues.map(\.id)) { await model.loadStreet(for: plan) }
        .calendarExportAlert(model.calendar)
    }

    private func topActions(_ plan: EveningPlan) -> some View {
        HStack(spacing: 10) {
            calendarButton(plan)
            shareButton(plan)
        }
    }

    private func calendarButton(_ plan: EveningPlan) -> some View {
        let added = model.calendar.isAdded(plan)
        return Button {
            Task { await model.calendar.add(plan) }
        } label: {
            Image(systemName: added ? "calendar.badge.checkmark" : "calendar.badge.plus")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.white)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 44, height: 44)
        }
        .buttonStyle(GlassButtonStyle(in: .circle))
        .disabled(added)
        .sensoryFeedback(.success, trigger: added) { _, now in now }
        .accessibilityLabel(added ? Text("Added to Calendar") : Text("Add to Calendar"))
    }

    @ViewBuilder
    private func shareButton(_ plan: EveningPlan) -> some View {
        let label = Image(systemName: "square.and.arrow.up")
            .font(.system(size: 17, weight: .medium))
            .foregroundStyle(.white)
            .frame(width: 44, height: 44)
        Group {
            if let link = model.shareLink {
                if let image = model.shareImage {
                    ShareLink(item: link, subject: Text(verbatim: plan.title), message: Text(verbatim: plan.shareText),
                              preview: SharePreview(plan.title, image: image)) { label }
                } else {
                    ShareLink(item: link, subject: Text(verbatim: plan.title), message: Text(verbatim: plan.shareText)) { label }
                }
            } else {
                ShareLink(item: plan.shareText, subject: Text(verbatim: plan.title)) { label }
            }
        }
        .buttonStyle(GlassButtonStyle(in: .circle))
        .accessibilityLabel("Share")
    }

    private func headline(_ plan: EveningPlan) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            KickerText(text: plan.kicker)

            Text(verbatim: plan.title)
                .font(Typo.serif(34))
                .tracking(-0.6)
                .lineSpacing(-3)
                .prettyWrap()

            if let summary = plan.summary {
                Text(verbatim: summary)
                    .font(Typo.callout)
                    .foregroundStyle(Color.white.opacity(0.7))
                    .lineSpacing(3)
                    .prettyWrap()
            }

            FlowLayout(spacing: 8) {
                if let window = plan.timeWindow {
                    InfoPill(icon: Icons.clock, text: window)
                }
                if let walking = plan.walkingText {
                    InfoPill(icon: Icons.walk, text: walking)
                }
                InfoPill(text: plan.stopsText)
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func actions(_ plan: EveningPlan) -> some View {
        VStack(spacing: 10) {
            PrimaryButton(title: router.accepted ? plan.keptLabel : "Keep this plan", icon: router.accepted ? nil : Icons.check) {
                router.acceptPlan()
            }
            if !router.accepted, plan.isTonight, let kept = library.keptTitleTonight(), kept != plan.title {
                HintText(text: "Replaces “\(kept)”, kept earlier for tonight")
                    .padding(.bottom, 6)
            }
            HStack(spacing: 10) {
                SecondaryButton(title: "Adjust", icon: Icons.pencil) { model.isAdjusting = true }
                SecondaryButton(title: "Something else", icon: Icons.refresh) { router.tryAnotherPlan() }
            }
        }
    }

    private var empty: some View {
        VStack(spacing: 18) {
            Text("No plan yet")
                .font(Typo.title3)
            SecondaryButton(title: "Plan tonight") { router.startPlan() }
                .padding(.horizontal, 80)
        }
    }
}
