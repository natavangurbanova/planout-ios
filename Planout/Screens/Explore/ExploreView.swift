//
//  ExploreView.swift
//  Planout
//

import SwiftUI

struct ExploreView: View {
    @Environment(AppRouter.self) private var router
    @Environment(LocationStore.self) private var locations
    @Environment(EntitlementStore.self) private var entitlements
    @State private var model = ExploreViewModel(venues: VenueCatalog.shared)
    @FocusState private var isSearchFocused: Bool

    private static let freeRailLimit = 3

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                searchField

                if !model.searchResults.isEmpty || model.isSearching {
                    searchResultsSection
                } else if let failure = model.failure {
                    emptyState(failure)
                } else {
                    if model.isLoading && model.highlights.isEmpty {
                        loadingRails
                    } else {
                        highlights
                    }
                    rails
                    nearYouRail
                }

                moodBoards
            }
            .padding(.horizontal, Theme.Metric.screenPadH)
            .padding(.bottom, Theme.Metric.tabBarClearance)
        }
        .scrollDismissesKeyboard(.immediately)
        .scrollIndicators(.hidden)
        .background(alignment: .top) {
            RadialGlow(color: Theme.Palette.clay, opacity: 0.22, diameter: 460, blur: 0, falloff: 0.72)
                .frame(height: 320)
                .offset(y: -140)
        }
        .task(id: locations.selected) {
            await model.load(around: locations.selected)
        }
        .task(id: model.searchQuery) { await model.runSearch(around: locations.selected) }
        .sheet(isPresented: $model.isChoosingLocation) { LocationPickerSheet() }
        .sheet(item: $model.selectedVenue) { venue in
            VenueDetailSheet(venue: venue) { chosen in
                model.selectedVenue = nil
                router.planAround(chosen)
            }
        }
        .sensoryFeedback(.selection, trigger: model.selectedVenue?.id) { _, new in new != nil }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Explore")
                    .font(Typo.serif(32))
                    .tracking(-0.4)
                Text("A little inspiration — then go out.")
                    .font(Typo.subhead)
                    .foregroundStyle(Color.white.opacity(0.45))
            }

            Button { model.isChoosingLocation = true } label: {
                HStack(spacing: 8) {
                    IconView(icon: Icons.pin, size: 14, color: Theme.Palette.accent, lineWidth: 1.5)
                    Text(verbatim: locations.selected?.name ?? String(localized: "Choose a place"))
                        .font(Typo.sans(14, .medium))
                    IconView(icon: Icons.chevronRight, size: 11, color: Color.white.opacity(0.35), lineWidth: 1.7)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .frame(height: 38)
            }
            .buttonStyle(GlassButtonStyle(in: .capsule))
        }
    }

    private var highlights: some View {
        ExploreSection(title: "Worth going tonight", tint: Theme.Palette.accent, icon: Icons.sparkle) {
            HStack(spacing: 11) {
                ForEach(model.highlights) { venue in
                    Button { model.selectedVenue = venue } label: {
                        HighlightCard(venue: venue, showsDistance: locations.measuresFromYou)
                    }
                    .buttonStyle(LiftButtonStyle())
                }
            }
        }
    }

    private var loadingRails: some View {
        VStack(alignment: .leading, spacing: 24) {
            ExploreSection(title: "Worth going tonight") {
                HStack(spacing: 11) {
                    ForEach(0..<3, id: \.self) { _ in HighlightSkeleton() }
                }
            }
            .scrollDisabled(true)
            RailSkeleton()
            RailSkeleton()
        }
        .shimmer()
        .transition(.opacity)
    }

    private var rails: some View {
        ForEach(model.rails) { rail in
            let limit = entitlements.isPro ? rail.venues.count : Self.freeRailLimit
            let shown = Array(rail.venues.prefix(limit))

            ExploreSection(
                title: rail.category.label,
                tint: rail.category.tint,
                icon: rail.category.icon
            ) {
                HStack(spacing: 11) {
                    ForEach(shown) { venue in
                        Button { model.selectedVenue = venue } label: {
                            VenueChipCard(venue: venue, showsDistance: locations.measuresFromYou)
                        }
                        .buttonStyle(LiftButtonStyle())
                    }

                    if !entitlements.isPro && rail.venues.count > limit {
                        Button { router.go(.paywall) } label: {
                            MoreWithProCard(count: rail.venues.count - limit)
                        }
                        .buttonStyle(LiftButtonStyle())
                    }
                }
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            IconView(icon: Icons.compass, size: 15, color: Theme.Palette.accent, lineWidth: 1.6)
            TextField("Search places — sushi, jazz, rooftop…", text: $model.searchQuery)
                .font(Typo.sans(15))
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($isSearchFocused)
            if model.isSearching {
                ProgressView().controlSize(.small).tint(Theme.Ink.tertiary)
            } else if !model.searchQuery.isEmpty {
                Button { model.searchQuery = "" } label: {
                    IconView(icon: Icons.close, size: 12, color: Color.white.opacity(0.4), lineWidth: 1.8)
                        .frame(width: 28, height: 28)
                        .contentShape(.circle)
                }
                .buttonStyle(LiftButtonStyle(pressedScale: 0.85))
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 15)
        .frame(height: 48)
        .glassSurface(in: .rect(cornerRadius: Theme.R.lg), tint: Theme.Palette.accent.opacity(0.16))
    }

    @ViewBuilder
    private var searchResultsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            KickerText(text: "Results", color: Theme.Ink.quaternary)

            if model.searchResults.isEmpty {
                VStack(spacing: 10) {
                    ForEach(0..<3, id: \.self) { _ in
                        HStack(spacing: 13) {
                            SkeletonBlock(width: 46, height: 46, radius: Theme.R.chip)
                            VStack(alignment: .leading, spacing: 7) {
                                SkeletonBlock(width: 160, height: 14)
                                SkeletonBlock(width: 100, height: 11)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .glassSurface(in: .rect(cornerRadius: Theme.R.lg))
                    }
                }
                .shimmer()
            } else {
                VStack(spacing: 10) {
                    ForEach(model.searchResults) { venue in
                        Button { model.selectedVenue = venue } label: {
                            VenueRow(venue: venue, showsDistance: locations.measuresFromYou)
                        }
                        .buttonStyle(LiftButtonStyle(pressedScale: 0.98))
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var nearYouRail: some View {
        if locations.measuresFromYou, !model.nearYou.isEmpty {
            ExploreSection(title: "Within walking distance", tint: Theme.Palette.sage, icon: Icons.walk) {
                HStack(spacing: 11) {
                    ForEach(model.nearYou) { venue in
                        Button { model.selectedVenue = venue } label: {
                            VenueChipCard(venue: venue, showsDistance: locations.measuresFromYou)
                        }
                        .buttonStyle(LiftButtonStyle())
                    }
                }
            }
        }
    }

    private var moodBoards: some View {
        VStack(alignment: .leading, spacing: 12) {
            KickerText(text: "Mood boards", color: Theme.Ink.quaternary)

            VStack(spacing: 12) {
                ForEach(PlanData.boards) { board in
                    Button {
                        router.startPlan(mood: board.mood)
                    } label: {
                        MoodBoardCard(board: board)
                    }
                    .buttonStyle(LiftButtonStyle())
                }
            }
        }
    }

    private func emptyState(_ message: LocalizedStringResource) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            IconView(icon: Icons.compass, size: 22, color: Theme.Palette.accent, lineWidth: 1.4)
            Text(message)
                .font(Typo.callout)
                .foregroundStyle(Theme.Ink.secondary)
                .prettyWrap()

            HStack(spacing: 10) {
                SecondaryButton(title: "Choose a place") { model.isChoosingLocation = true }
                SecondaryButton(title: "Try again") {
                    Task {
                        await model.load(around: locations.selected, force: true)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Theme.Grad.glass, in: .rect(cornerRadius: Theme.R.card))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.R.card)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
        }
    }
}
