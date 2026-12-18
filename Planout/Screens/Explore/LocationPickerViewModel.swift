//
//  LocationPickerViewModel.swift
//  Planout
//

import CoreLocation

@Observable
@MainActor
final class LocationPickerViewModel {
    enum Scope { case cities, areas }

    var query = ""
    var isPickingOnMap = false
    private(set) var results: [PlanLocation] = []
    private(set) var isSearching = false
    private(set) var isLocating = false

    private let scope: Scope
    private let search = CitySearch()
    private var center: CLLocationCoordinate2D?

    init(scope: Scope = .cities) {
        self.scope = scope
    }

    func searchNear(_ location: PlanLocation?) {
        center = location?.coordinate
    }

    var showsNoResults: Bool {
        results.isEmpty && !isSearching && query.trimmingCharacters(in: .whitespaces).count >= 2
    }

    func runSearch() async {
        guard query.trimmingCharacters(in: .whitespaces).count >= 2 else {
            results = []
            isSearching = false
            return
        }
        isSearching = true
        try? await Task.sleep(for: .milliseconds(350))
        guard !Task.isCancelled else { return }

        let found = switch scope {
        case .cities: await search.cities(matching: query)
        case .areas: await search.areas(matching: query, near: center)
        }
        guard !Task.isCancelled else { return }
        results = found
        isSearching = false
    }

    func deviceLocation(using locationManager: LocationManager) async -> PlanLocation? {
        isLocating = true
        defer { isLocating = false }
        return await locationManager.planLocation()
    }
}
