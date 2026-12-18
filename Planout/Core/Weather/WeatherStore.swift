//
//  WeatherStore.swift
//  Planout
//

import CoreLocation
import Foundation
import OSLog
import WeatherKit

nonisolated struct EveningWeather: Equatable, Sendable {
    let temperature: Measurement<UnitTemperature>
    let condition: String
    let symbolName: String
    let rainChanceTonight: Double
    let fetchedAt: Date

    var temperatureText: String {
        temperature.formatted(.measurement(width: .narrow, usage: .weather, numberFormatStyle: .number.precision(.fractionLength(0))))
    }
}

nonisolated struct WeatherCredit: Equatable, Sendable {
    let markDarkURL: URL
    let markLightURL: URL
    let legalPageURL: URL
}

@Observable
@MainActor
final class WeatherStore {

    private(set) var current: EveningWeather?
    private(set) var credit: WeatherCredit?

    private var fetchedKey: String?
    private let logger = Logger(subsystem: "com.natavangurbanova.Planout", category: "weather")
    private static let freshFor: TimeInterval = 30 * 60

    func refresh(for location: PlanLocation?) async {
        guard let location else {
            current = nil
            fetchedKey = nil
            return
        }

        let key = String(format: "%.2f,%.2f", location.latitude, location.longitude)
        if key == fetchedKey, let current, Date.now.timeIntervalSince(current.fetchedAt) < Self.freshFor {
            return
        }

        do {
            let (now, hourly) = try await WeatherService.shared.weather(
                for: location.clLocation,
                including: .current, .hourly
            )
            let tonight = hourly.forecast.filter { $0.date >= .now && $0.date <= .now.addingTimeInterval(6 * 3600) }

            current = EveningWeather(
                temperature: now.temperature,
                condition: now.condition.description,
                symbolName: now.symbolName,
                rainChanceTonight: tonight.map(\.precipitationChance).max() ?? 0,
                fetchedAt: .now
            )
            fetchedKey = key

            if credit == nil {
                let attribution = try await WeatherService.shared.attribution
                credit = WeatherCredit(
                    markDarkURL: attribution.combinedMarkDarkURL,
                    markLightURL: attribution.combinedMarkLightURL,
                    legalPageURL: attribution.legalPageURL
                )
            }
        } catch {
            logger.error("weather failed: \(error.localizedDescription, privacy: .public)")
            if key != fetchedKey { current = nil }
        }
    }
}
