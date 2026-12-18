//
//  ExploreViewModel.swift
//  Planout
//

import Foundation

@Observable
@MainActor
final class ExploreViewModel {

    struct Rail: Identifiable {
        let category: VenueCategory
        var venues: [Venue]
        var id: String { category.rawValue }
    }

    private(set) var rails: [Rail] = []
    private(set) var highlights: [Venue] = []
    private(set) var nearYou: [Venue] = []
    private(set) var isLoading = false
    private(set) var failure: LocalizedStringResource?

    var searchQuery = ""
    private(set) var searchResults: [Venue] = []
    private(set) var isSearching = false

    var selectedVenue: Venue?
    var isChoosingLocation = false

    private let venues: VenueServiceProtocol
    private var loadedKey: String?

    private static let cityRadius: Double = 20_000
    private static let walkingRadius: Double = 2_000

    init(venues: VenueServiceProtocol = VenueCatalog.shared) {
        self.venues = venues
    }

    func load(around location: PlanLocation?, force: Bool = false) async {
        guard let location else {
            failure = "Choose where you are to see what's around you."
            return
        }

        let key = "\(location.latitude),\(location.longitude)"
        guard force || key != loadedKey else { return }

        isLoading = true
        failure = nil
        defer { isLoading = false }

        enum Outcome {
            case found([Venue])
            case empty
            case offline
        }

        let venueService = venues
        let outcomes = await withTaskGroup(of: (VenueCategory, Outcome).self) { group in
            for category in VenueCategory.allCases {
                group.addTask {
                    do {
                        let venues = try await venueService.venues(
                            near: location.coordinate,
                            category: category,
                            radius: Self.cityRadius,
                            limit: 15
                        )
                        return (category, venues.isEmpty ? .empty : .found(venues))
                    } catch VenueServiceError.offline {
                        return (category, .offline)
                    } catch {
                        return (category, .empty)
                    }
                }
            }

            var collected: [VenueCategory: Outcome] = [:]
            for await (category, outcome) in group {
                collected[category] = outcome
            }
            return collected
        }

        let loaded = VenueCategory.allCases.compactMap { category -> Rail? in
            guard case .found(let venues) = outcomes[category] else { return nil }
            return Rail(category: category, venues: venues.filter { !VenueQuality.isOffLimits($0) })
        }
        let offline = outcomes.values.contains { if case .offline = $0 { true } else { false } }

        rails = loaded
        highlights = Array(loaded.compactMap { VenueQuality.worthShowing($0.venues, limit: 1).first }.prefix(6))
        nearYou = Array(
            loaded.flatMap(\.venues)
                .filter { $0.distance <= Self.walkingRadius }
                .sorted { $0.distance < $1.distance }
                .prefix(8)
        )
        loadedKey = loaded.isEmpty ? nil : key

        if loaded.isEmpty {
            failure = offline
                ? "We couldn't reach the map. Check your connection and try again."
                : "We couldn't find much around here. Try another place."
        }
    }

    func runSearch(around location: PlanLocation?) async {
        let trimmed = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let location, trimmed.count >= 2 else {
            searchResults = []
            return
        }

        try? await Task.sleep(for: .milliseconds(350))
        guard !Task.isCancelled else { return }

        isSearching = true
        defer { isSearching = false }
        searchResults = (try? await venues.places(
            matching: trimmed, near: location.coordinate, radius: Self.cityRadius, limit: 20
        )) ?? []
    }
}
