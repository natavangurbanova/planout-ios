//
//  HomeViewModel.swift
//  Planout
//

import CoreLocation
import Foundation

@Observable
@MainActor
final class HomeViewModel {

    private(set) var nearby: [Venue] = []
    private(set) var isLoadingNearby = false

    private let venues: VenueServiceProtocol
    private var loadedFor: String?

    init(venues: VenueServiceProtocol = VenueCatalog.shared) {
        self.venues = venues
    }

    func loadNearby(around location: PlanLocation?) async {
        guard let location else { return }
        let key = "\(location.latitude),\(location.longitude)"
        guard key != loadedFor else { return }

        isLoadingNearby = true
        defer { isLoadingNearby = false }

        let venueService = venues
        let found = await withTaskGroup(of: [Venue].self) { group in
            for category in [VenueCategory.eat, .drink] {
                group.addTask {
                    (try? await venueService.venues(
                        near: location.coordinate,
                        category: category,
                        radius: 20_000,
                        limit: 8
                    )) ?? []
                }
            }
            var collected: [Venue] = []
            for await result in group { collected.append(contentsOf: result) }
            return collected
        }

        nearby = VenueQuality.worthShowing(found, limit: 8)
        loadedFor = found.isEmpty ? nil : key
    }

    static func greeting(at date: Date, name: String?) -> LocalizedStringResource {
        switch (Calendar.current.component(.hour, from: date), name) {
        case (0..<EveningDay.rolloverHour, .some(let name)): "Good evening, \(name)"
        case (0..<EveningDay.rolloverHour, nil): "Good evening"
        case (0..<12, .some(let name)): "Good morning, \(name)"
        case (12..<17, .some(let name)): "Good afternoon, \(name)"
        case (_, .some(let name)): "Good evening, \(name)"
        case (0..<12, nil): "Good morning"
        case (12..<17, nil): "Good afternoon"
        case (_, nil): "Good evening"
        }
    }

    static func dateLine(at date: Date, weather: EveningWeather? = nil) -> LocalizedStringResource {
        let day = date.formatted(.dateTime.weekday(.wide))
        if let weather {
            return "\(day) · \(weather.temperatureText) \(weather.condition)"
        }
        return "\(day) · \(date.formatted(date: .omitted, time: .shortened))"
    }
}

extension Screen {
    var nextStepLabel: LocalizedStringResource {
        switch self {
        case .who: "Next: who's coming"
        case .mood: "Next: how you feel"
        case .kind: "Next: what kind of evening"
        case .spend: "Next: your budget"
        case .range: "Next: how far you'll go"
        case .note: "Next: anything else"
        default: "Next: review and plan"
        }
    }
}
