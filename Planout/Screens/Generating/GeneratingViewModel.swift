//
//  GeneratingViewModel.swift
//  Planout
//

import CoreLocation
import Foundation

@Observable
@MainActor
final class GeneratingViewModel {

    struct Dependencies {
        let router: AppRouter
        let plans: PlanStore
        let library: PlanLibrary
        let locations: LocationStore
        let locationManager: LocationManager
        let weather: WeatherStore
        let entitlements: EntitlementStore
    }

    enum Phase: Equatable {
        case building
        case needsLocationAccess
        case locationOff
        case problem(PlanProblem)
    }

    private(set) var phase = Phase.building
    private(set) var lineIndex = 0
    var isChoosingLocation = false
    var isAskingConsent = false

    private var dependencies: Dependencies?

    private static let minimumBuildTime: TimeInterval = 1.8
    private static let lineInterval: Duration = .milliseconds(1800)

    func lines(for draft: PlanDraft, area: String?) -> [LocalizedStringResource] {
        let company: String = switch draft.people {
        case 1: String(localized: "you")
        case 2: String(localized: "two")
        default: String(localized: "\(draft.people) of you")
        }
        let feel = Vibe.allCases.first(where: draft.vibes.contains).map { String(localized: $0.label).lowercased() }
            ?? String(localized: "good")
        var lines: [LocalizedStringResource] = []
        if let area { lines.append("Looking around \(area)…") }
        lines.append("Finding somewhere \(feel) for \(company)…")
        lines.append("Checking what's usually open tonight…")
        lines.append("Working out the walks between stops…")
        return lines
    }

    func loadingLine(for draft: PlanDraft, area: String?) -> LocalizedStringResource {
        let lines = lines(for: draft, area: area)
        return lines[lineIndex % lines.count]
    }

    func start(with dependencies: Dependencies) async {
        self.dependencies = dependencies
        if PlannerConfig.isConfigured, AIConsent.current == .undecided, !dependencies.router.draft.nightIn {
            isAskingConsent = true
            return
        }
        await build()
    }

    func decideConsent(_ decision: AIConsent) async {
        AIConsent.current = decision
        await build()
    }

    func apply(_ fix: PlanFix) async {
        dependencies?.router.update { $0.apply(fix) }
        await build()
    }

    func planWithoutAnchor() async {
        dependencies?.router.anchorVenue = nil
        await build()
    }

    func locationAccessChanged(to access: LocationManager.Access) async {
        guard phase == .locationOff, access == .allowed else { return }
        await build()
    }

    func grantAccess() async {
        guard let locationManager = dependencies?.locationManager else { return }
        locationManager.requestAccess()
        for _ in 0..<60 {
            if locationManager.access != .notDetermined { break }
            try? await Task.sleep(for: .milliseconds(250))
        }
        phase = .building
        await build()
    }

    func cycleLines(using animate: (() -> Void) -> Void) async {
        while !Task.isCancelled {
            try? await Task.sleep(for: Self.lineInterval)
            guard !Task.isCancelled, phase == .building else { continue }
            animate { lineIndex += 1 }
        }
    }

    func build() async {
        guard let dependencies else { return }
        let router = dependencies.router
        let plans = dependencies.plans

        phase = .building
        plans.clearProblem()
        let started = Date.now

        let location: PlanLocation
        if router.draft.nightIn {
            location = dependencies.locations.selected ?? PlanLocation(
                name: String(localized: "Home"),
                coordinate: CLLocationCoordinate2D(latitude: 0, longitude: 0),
                isCurrentLocation: false
            )
        } else {
            guard let resolved = await resolveLocation(dependencies) else {
                if phase == .building { phase = .problem(.noLocation) }
                return
            }
            location = resolved
            await dependencies.weather.refresh(for: location)
        }

        let consent = AIConsent.current
        let plan = await plans.generate(
            draft: router.draft,
            location: location,
            isRetry: router.wantsDifferentPlan,
            anchor: router.anchorVenue,
            measuredFromYou: location.isCurrentLocation && dependencies.locations.measuresFromYou,
            weather: dependencies.weather.current,
            aiUserID: PlannerConfig.isConfigured && consent == .granted ? dependencies.entitlements.appUserID : nil
        )

        guard !Task.isCancelled else { return }
        guard let plan else {
            if plans.problem == .freeLimit {
                router.upgradeToKeepPlanning()
            } else {
                phase = .problem(plans.problem ?? .noMatch(PlanStore.defaultFixes(for: router.draft)))
                Telemetry.log(.planFailed)
            }
            return
        }

        await settle(since: started)
        guard !Task.isCancelled else { return }
        router.anchorVenue = nil
        dependencies.library.recordGeneration(of: plan)
        Telemetry.log(.planMade, ["stops": plan.steps.count, "ai": consent == .granted])
        router.go(.result)
    }

    private func resolveLocation(_ dependencies: Dependencies) async -> PlanLocation? {
        let locations = dependencies.locations
        let locationManager = dependencies.locationManager

        if let saved = locations.selected, !saved.isCurrentLocation { return saved }

        switch locationManager.access {
        case .notDetermined:
            phase = .needsLocationAccess
            return nil
        case .denied, .restricted:
            phase = .locationOff
            return nil
        default:
            break
        }

        if let device = await locationManager.currentLocation() {
            let name = await locationManager.placeName(for: device) ?? String(localized: "Nearby")
            let resolved = PlanLocation(name: name, coordinate: device.coordinate, isCurrentLocation: true)
            locations.updateFromDevice(resolved)
            return resolved
        }

        return locations.selected
    }

    private func settle(since start: Date) async {
        let elapsed = Date.now.timeIntervalSince(start)
        if elapsed < Self.minimumBuildTime {
            try? await Task.sleep(for: .seconds(Self.minimumBuildTime - elapsed))
        }
    }
}
