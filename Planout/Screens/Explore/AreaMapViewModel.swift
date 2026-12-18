//
//  AreaMapViewModel.swift
//  Planout
//

import CoreLocation

@Observable
@MainActor
final class AreaMapViewModel {
    enum Located {
        case found(PlanLocation)
        case blocked
        case failed
    }

    private(set) var area: PlanLocation?
    private(set) var isNaming = false
    private(set) var isLocating = false
    var query = ""
    private(set) var results: [PlanLocation] = []
    private(set) var isSearching = false

    private let search = CitySearch()
    private var held: PlanLocation?

    func hold(_ location: PlanLocation) {
        held = location
        area = location
        isNaming = false
    }

    func settle(at coordinate: CLLocationCoordinate2D) async {
        if let held, held.clLocation.distance(from: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)) < 80 {
            area = held
            isNaming = false
            return
        }
        held = nil
        isNaming = true
        try? await Task.sleep(for: .milliseconds(300))
        guard !Task.isCancelled else { return }
        let found = await search.area(at: coordinate)
        guard !Task.isCancelled else { return }
        area = found ?? PlanLocation(name: String(localized: "Pinned spot"), coordinate: coordinate, isCurrentLocation: false)
        isNaming = false
    }

    func locate(using locationManager: LocationManager) async -> Located {
        if locationManager.access == .denied || locationManager.access == .restricted { return .blocked }
        isLocating = true
        defer { isLocating = false }
        guard let location = await locationManager.planLocation() else {
            return locationManager.access == .allowed ? .failed : .blocked
        }
        hold(location)
        return .found(location)
    }

    var showsNoResults: Bool {
        results.isEmpty && !isSearching && query.trimmingCharacters(in: .whitespaces).count >= 2
    }

    func runSearch(near coordinate: CLLocationCoordinate2D?) async {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count >= 2 else {
            results = []
            isSearching = false
            return
        }
        isSearching = true
        try? await Task.sleep(for: .milliseconds(350))
        guard !Task.isCancelled else { return }
        let finder = search
        async let anywhere = finder.cities(matching: text)
        async let nearby = finder.areas(matching: text, near: coordinate)
        let found = await anywhere + nearby
        guard !Task.isCancelled else { return }
        var seen = Set<String>()
        results = Array(found.filter { seen.insert($0.name).inserted }.prefix(8))
        isSearching = false
    }

    func choose(_ location: PlanLocation) {
        query = ""
        results = []
        hold(location)
    }
}
