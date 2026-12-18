//
//  HomeView.swift
//  Planout
//

import SwiftUI

struct HomeView: View {
    @Environment(AppRouter.self) private var router
    @Environment(SessionStore.self) private var session
    @Environment(PlanStore.self) private var plans
    @Environment(LocationStore.self) private var locations
    @Environment(WeatherStore.self) private var weather
    @State private var model = HomeViewModel()
    @State private var isChoosingLocation = false
    @State private var selectedVenue: Venue?
    @State private var calendar = CalendarExportModel()

    var body: some View {
        @Bindable var model = model
        return ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HomeHeader(
                    user: session.user,
                    locationName: locations.selected?.name,
                    weather: weather.current,
                    onAvatarTap: { router.go(.profile) },
                    onLocationTap: { isChoosingLocation = true }
                )

                if let plan = plans.current, router.planned, !plan.hasEnded() {
                    TonightCard(plan: plan, calendar: calendar)
                        .transition(.opacity)
                    if router.hasPlanInProgress {
                        ContinuePlanningCard()
                            .transition(.opacity)
                    } else {
                        SecondaryButton(title: "Plan something else", icon: Icons.refresh) {
                            router.startPlan()
                        }
                    }
                } else if router.hasPlanInProgress {
                    ContinuePlanningCard()
                        .transition(.opacity)
                    QuickStarts(title: "Or start from")
                } else if let plan = plans.current, router.planStage == .result, !plan.hasEnded() {
                    UnkeptPlanCard(plan: plan)
                        .transition(.opacity)
                    QuickStarts(title: "Or start from")
                } else {
                    PlanTonightCard()
                        .transition(.opacity)
                    QuickStarts(title: "Quick starts")
                }

                AroundYouRail(
                    venues: model.nearby,
                    isLoading: model.isLoadingNearby,
                    placeName: locations.selected?.name,
                    showsDistance: locations.measuresFromYou,
                    onSelect: { selectedVenue = $0 },
                    onSeeAll: { router.go(.explore) }
                )

                if weather.current != nil, let credit = weather.credit {
                    WeatherAttributionRow(credit: credit)
                }
            }
            .padding(.horizontal, Theme.Metric.screenPadH)
            .padding(.bottom, Theme.Metric.tabBarClearance)
        }
        .scrollIndicators(.hidden)
        .background(alignment: .top) { FlowGlow() }
        .sheet(isPresented: $isChoosingLocation) { LocationPickerSheet() }
        .sheet(item: $selectedVenue) { venue in
            VenueDetailSheet(venue: venue) { chosen in
                selectedVenue = nil
                router.planAround(chosen)
            }
        }
        .task(id: locations.selected) {
            await model.loadNearby(around: locations.selected)
        }
        .task(id: locations.selected) {
            await weather.refresh(for: locations.selected)
        }
        .calendarExportAlert(calendar)
        .promptsForReviewAtMilestones()
    }
}

struct HeroCard<Content: View>: View {
    var padding = EdgeInsets(top: 26, leading: 24, bottom: 22, trailing: 24)
    @ViewBuilder var content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(alignment: .topTrailing) {
                RadialGlow(color: .white, opacity: 0.22, diameter: 260, falloff: 0.66)
                    .offset(x: 70, y: -130)
            }
            .background(DiagonalHatch(angle: .degrees(135), spacing: 9, color: Color.white.opacity(0.035)))
            .background(Theme.Grad.tonight)
            .clipShape(.rect(cornerRadius: Theme.R.hero))
            .heroShadow()
    }
}

private struct PlanTonightCard: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        HeroCard {
            VStack(alignment: .leading, spacing: 10) {
                KickerText(text: "Tonight · nothing planned yet", color: Color.white.opacity(0.72))
                Text("Plan tonight")
                    .font(Typo.serif(40))
                    .tracking(Typo.Track.hero)
                Text("Tell us who and how you feel — we'll find real places nearby, with times and walks.")
                    .font(Typo.callout)
                    .foregroundStyle(Color.white.opacity(0.78))
                    .lineSpacing(3)
                    .prettyWrap()
                OnCardButton(title: "Start planning", icon: Icons.arrowRight) {
                    router.startPlan()
                }
                .padding(.top, 10)
                if PlanGenerator.isLateNight(.now, calendar: .current) {
                    PlainTextButton(title: "Plan tomorrow evening instead", font: Typo.footnote, color: Color.white.opacity(0.75), height: 32) {
                        router.planTomorrow()
                    }
                }
            }
        }
    }
}

private struct ContinuePlanningCard: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        HeroCard(padding: EdgeInsets(top: 24, leading: 22, bottom: 20, trailing: 22)) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    KickerText(text: "Pick up where you left off", color: Color.white.opacity(0.72))
                    Spacer()
                    InfoPill(text: String(localized: "\(router.answeredSteps) of \(router.flowSteps.count)"))
                }
                Text("Continue planning")
                    .font(Typo.serif(34))
                    .tracking(Typo.Track.hero)

                HStack(spacing: 5) {
                    ForEach(0..<router.flowSteps.count, id: \.self) { index in
                        Capsule()
                            .fill(index < router.answeredSteps ? Color.white : Color.white.opacity(0.2))
                            .frame(height: 4)
                    }
                }

                FlowLayout(spacing: 6) {
                    ForEach(router.draft.summaryItems.prefix(4)) { item in
                        InfoPill(text: item.text)
                    }
                }

                Text(router.nextOpenStep.nextStepLabel)
                    .font(Typo.sans(13.5))
                    .foregroundStyle(Color.white.opacity(0.75))

                OnCardButton(title: "Continue", icon: Icons.arrowRight) {
                    router.go(router.planStage)
                }
                .padding(.top, 4)

                PlainTextButton(title: "Start fresh instead", font: Typo.footnote, color: Color.white.opacity(0.7), height: 32) {
                    router.startPlan()
                }
            }
        }
    }
}

private struct UnkeptPlanCard: View {
    @Environment(AppRouter.self) private var router
    let plan: EveningPlan

    var body: some View {
        HeroCard {
            VStack(alignment: .leading, spacing: 12) {
                KickerText(text: "\(plan.dayLabel) · not kept yet", color: Color.white.opacity(0.72))
                Text(verbatim: plan.title)
                    .font(Typo.serif(34))
                    .tracking(Typo.Track.hero)
                    .lineSpacing(-3)
                    .prettyWrap()
                if let summary = plan.summary {
                    Text(verbatim: summary)
                        .font(Typo.footnote)
                        .foregroundStyle(Color.white.opacity(0.75))
                        .lineSpacing(2)
                        .prettyWrap()
                }
                OnCardButton(title: "See the plan", icon: Icons.arrowRight) {
                    router.go(.result)
                }
                .padding(.top, 4)
                PlainTextButton(title: "Start fresh instead", font: Typo.footnote, color: Color.white.opacity(0.7), height: 32) {
                    router.startPlan()
                }
            }
        }
    }
}

private struct QuickStarts: View {
    @Environment(AppRouter.self) private var router
    let title: LocalizedStringResource

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(Typo.title4)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(PlanPreset.allCases) { preset in
                    Button { router.startPlan(preset) } label: {
                        HStack(spacing: 11) {
                            IconView(icon: preset.icon, size: 17, color: Theme.Palette.accent, lineWidth: 1.5)
                                .frame(width: 34, height: 34)
                                .background(Theme.Palette.accent.opacity(0.13), in: .rect(cornerRadius: 11))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(preset.title)
                                    .font(Typo.sans(14.5, .semibold))
                                    .tracking(Typo.Track.tight)
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.85)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text(preset.subtitle)
                                    .font(Typo.caption2)
                                    .foregroundStyle(Color.white.opacity(0.45))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, minHeight: 68)
                        .background(Theme.Grad.glass, in: .rect(cornerRadius: Theme.R.xl))
                        .overlay { RoundedRectangle(cornerRadius: Theme.R.xl).stroke(Color.white.opacity(0.09), lineWidth: 1) }
                        .contentShape(.rect(cornerRadius: Theme.R.xl))
                    }
                    .buttonStyle(LiftButtonStyle())
                }
            }
        }
    }
}
