//
//  GeneratingView.swift
//  Planout
//

import CoreLocation
import SwiftUI

struct GeneratingView: View {
    @Environment(AppRouter.self) private var router
    @Environment(PlanStore.self) private var plans
    @Environment(PlanLibrary.self) private var library
    @Environment(LocationStore.self) private var locations
    @Environment(LocationManager.self) private var locationManager
    @Environment(WeatherStore.self) private var weather
    @Environment(EntitlementStore.self) private var entitlements
    @Environment(\.openURL) private var openURL
    @State private var model = GeneratingViewModel()

    private var dependencies: GeneratingViewModel.Dependencies {
        GeneratingViewModel.Dependencies(
            router: router, plans: plans, library: library, locations: locations,
            locationManager: locationManager, weather: weather, entitlements: entitlements
        )
    }

    var body: some View {
        @Bindable var model = model
        FlowScreen {
            HStack {
                CircleIconButton(icon: Icons.arrowLeft, label: "Back to answers", size: 36) { router.back() }
                Spacer()
                CircleIconButton(icon: Icons.close, label: "Stop planning", size: 36) { router.stopPlanning() }
            }

            Group {
                switch model.phase {
                case .needsLocationAccess: locationAccess
                case .locationOff: locationOff
                case .problem(let problem): view(for: problem)
                case .building: building
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.opacity)
        }
        .animation(Theme.Motion.standard, value: model.phase)
        .sheet(isPresented: $model.isChoosingLocation) { LocationPickerSheet() }
        .aiConsentSheet(isPresented: $model.isAskingConsent) { decision in
            Task { await model.decideConsent(decision) }
        }
        .task(id: locations.selected?.name) { await model.start(with: dependencies) }
        .task { await model.cycleLines { change in withAnimation(Theme.Motion.standard, change) } }
        .onChange(of: locationManager.access) { _, access in
            Task { await model.locationAccessChanged(to: access) }
        }
    }

    private var building: some View {
        VStack(spacing: 46) {
            Spacer(minLength: 0)
            HaloOrb(size: 128)
            VStack(spacing: 14) {
                Text("Building your evening…")
                    .font(Typo.serif(28))
                    .tracking(Typo.Track.title)
                Text(model.loadingLine(for: router.draft, area: locations.selected?.name))
                    .font(Typo.sans(14.5))
                    .foregroundStyle(Color.white.opacity(0.55))
                    .multilineTextAlignment(.center)
                    .contentTransition(.opacity)
                    .id(model.lineIndex)
                    .transition(.opacity)
            }
            if !router.draft.nightIn {
                OutlineStrip(outline: router.outline)
                    .padding(.top, -10)
            }
            Spacer(minLength: 0)
        }
    }

    private var locationAccess: some View {
        StateScreen(
            orb: .warm(Icons.pin),
            title: "Where should we look?",
            message: "Planout uses your location to find real places near you for tonight — and to work out the walks between them.",
            footnote: "Only used while you plan. Never shared with the places."
        ) {
            PrimaryButton(title: "Continue") { Task { await model.grantAccess() } }
            LinkText(title: "Choose a city instead", color: Theme.Palette.accentBright) { model.isChoosingLocation = true }
                .padding(.top, 6)
        }
    }

    private var locationOff: some View {
        StateScreen(
            orb: .muted(Icons.pin),
            title: "Location is off",
            message: "To find places near you, turn on Location for Planout in Settings. Or choose a city and plan from there.",
            footnote: "Your answers are saved."
        ) {
            PrimaryButton(title: "Open Settings") {
                if let url = URL(string: "app-settings:") { openURL(url) }
            }
            SecondaryButton(title: "Choose a city instead") { model.isChoosingLocation = true }
                .padding(.top, 10)
        }
    }

    @ViewBuilder
    private func view(for problem: PlanProblem) -> some View {
        switch problem {
        case .offline:
            StateScreen(
                orb: .dim,
                title: "We lost the connection",
                message: "Your answers are safe. Try again when you're back online — this didn't use a free plan."
            ) {
                PrimaryButton(title: "Try again", icon: Icons.refresh) { Task { await model.build() } }
                LinkText(title: "Back to my answers") { router.reviewPlan() }
                    .padding(.top, 6)
            } extra: {
                SoftCard(padding: EdgeInsets(top: 14, leading: 14, bottom: 14, trailing: 14)) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Saved answers")
                            .font(Typo.caption)
                            .foregroundStyle(Color.white.opacity(0.45))
                        FlowLayout(spacing: 6) {
                            ForEach(router.draft.summaryItems) { SummaryChip(item: $0) }
                        }
                    }
                }
                .padding(.top, 28)
            }
        case .noMatch(let fixes):
            NoMatchView(fixes: fixes) { fix in Task { await model.apply(fix) } }
        case .lateNight:
            NoMatchView(
                kicker: "It's late",
                title: "Most places have closed",
                message: "The places that fit this evening are usually closed by now. Plan a night in, or come back tomorrow evening.",
                fixes: [PlanFix(action: .nightIn)]
            ) { fix in Task { await model.apply(fix) } }
        case .anchorClosed(let name):
            StateScreen(
                orb: .muted(Icons.clock),
                title: "That place will be closed",
                message: "\(name) is usually closed by the time you'd get there. Pick another place, or plan it for another day."
            ) {
                PrimaryButton(title: "Plan without it") {
                    Task { await model.planWithoutAnchor() }
                }
                LinkText(title: "Back to my answers") { router.reviewPlan() }
                    .padding(.top, 6)
            }
        case .noLocation:
            StateScreen(
                orb: .muted(Icons.pin),
                title: "Where are you tonight?",
                message: "We couldn't work out where you are. Choose a city, or plan a night in."
            ) {
                PrimaryButton(title: "Choose a city") { model.isChoosingLocation = true }
                SecondaryButton(title: "Plan a night in instead") { Task { await model.apply(PlanFix(action: .nightIn)) } }
                    .padding(.top, 10)
            }
        case .freeLimit:
            EmptyView()
        }
    }
}

enum StateOrb {
    case warm(Icon)
    case muted(Icon)
    case dim
}

struct StateScreen<Actions: View, Extra: View>: View {
    let orb: StateOrb
    let title: LocalizedStringResource
    let message: LocalizedStringResource
    var footnote: LocalizedStringResource?
    @ViewBuilder var actions: Actions
    @ViewBuilder var extra: Extra

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 20)
            orbView
            Text(title)
                .font(Typo.serif(28))
                .tracking(Typo.Track.title)
                .multilineTextAlignment(.center)
                .padding(.top, 28)
            Text(message)
                .font(Typo.callout)
                .foregroundStyle(Color.white.opacity(0.7))
                .lineSpacing(3)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)
                .padding(.top, 12)
            if let footnote {
                Text(footnote)
                    .font(Typo.caption)
                    .foregroundStyle(Color.white.opacity(0.45))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 280)
                    .padding(.top, 14)
            }
            extra
            Spacer(minLength: 20)
            VStack(spacing: 0) { actions }
        }
    }

    @ViewBuilder
    private var orbView: some View {
        ZStack {
            Circle().stroke(ringColor.opacity(0.10), lineWidth: 1)
            Circle()
                .stroke(ringColor.opacity(0.20), style: StrokeStyle(lineWidth: 1, dash: isDashed ? [4, 4] : []))
                .padding(30)
            switch orb {
            case .warm(let icon):
                IconView(icon: icon, size: 30, color: .white, lineWidth: 1.5)
                    .frame(width: 84, height: 84)
                    .background(
                        RadialGradient(
                            colors: [Theme.Palette.accentBright.opacity(0.45), Theme.Palette.plum.opacity(0.35)],
                            center: .init(x: 0.38, y: 0.32), startRadius: 0, endRadius: 50
                        ),
                        in: .circle
                    )
                    .shadow(color: Theme.Palette.accentBright.opacity(0.35), radius: 30)
            case .muted(let icon):
                IconView(icon: icon, size: 30, color: Theme.Palette.lilac, lineWidth: 1.5)
                    .frame(width: 84, height: 84)
                    .background(Color.white.opacity(0.05), in: .circle)
                    .overlay { Circle().stroke(Color.white.opacity(0.12), lineWidth: 1) }
            case .dim:
                Circle()
                    .fill(RadialGradient(
                        colors: [Color(hex: 0x8A7A86), Color(hex: 0x4A3F55), Theme.Palette.aubergine],
                        center: .init(x: 0.38, y: 0.32), startRadius: 0, endRadius: 46
                    ))
                    .frame(width: 80, height: 80)
                    .opacity(0.8)
                    .shadow(color: Theme.Palette.lilac.opacity(0.18), radius: 20)
            }
        }
        .frame(width: 200, height: 200)
    }

    private var ringColor: Color {
        switch orb {
        case .warm: Theme.Palette.accentBright
        case .muted: Theme.Palette.lilac
        case .dim: .white
        }
    }

    private var isDashed: Bool {
        if case .warm = orb { return false }
        return true
    }
}

extension StateScreen where Extra == EmptyView {
    init(
        orb: StateOrb, title: LocalizedStringResource, message: LocalizedStringResource,
        footnote: LocalizedStringResource? = nil, @ViewBuilder actions: () -> Actions
    ) {
        self.init(orb: orb, title: title, message: message, footnote: footnote, actions: actions) { EmptyView() }
    }
}

private struct NoMatchView: View {
    @Environment(AppRouter.self) private var router
    var kicker: LocalizedStringResource = "Almost"
    var title: LocalizedStringResource = "Nothing quite fits tonight"
    var message: LocalizedStringResource?
    let fixes: [PlanFix]
    let onFix: (PlanFix) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StepHeader(
                kicker: kicker,
                title: title,
                subtitle: message ?? "We couldn't find places that fit all of that nearby. One change usually does it."
            )
            .padding(.top, 40)
            .padding(.bottom, 26)

            Text("One tap to try again")
                .font(Typo.caption)
                .foregroundStyle(Color.white.opacity(0.45))
                .padding(.horizontal, 2)
                .padding(.bottom, 10)

            VStack(spacing: 10) {
                ForEach(Array(fixes.enumerated()), id: \.element.id) { index, fix in
                    OptionRow(
                        icon: fix.icon,
                        title: fix.title,
                        detail: fix.detail,
                        isSelected: index == 0,
                        action: { onFix(fix) }
                    ) {
                        IconView(icon: Icons.chevronRight, size: 12, color: Color.white.opacity(0.35), lineWidth: 1.8)
                    }
                }
            }

            Spacer(minLength: 16)

            HintText(text: "This didn't use a free plan.")
                .padding(.bottom, 4)
            LinkText(title: "Change my answers") { router.reviewPlan() }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
