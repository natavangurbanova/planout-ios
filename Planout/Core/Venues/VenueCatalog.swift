//
//  VenueCatalog.swift
//  Planout
//

import CoreLocation
import Foundation
import Synchronization

nonisolated final class VenueCatalog: VenueServiceProtocol, Sendable {

    static let shared = VenueCatalog()

    private struct Entry {
        let stored: Date
        let venues: [Venue]
    }

    private let underlying = MapKitVenueService()
    private let cache = Mutex<[String: Entry]>([:])
    private let inFlight = Mutex<[String: Task<[Venue], Error>]>([:])
    private let active = Mutex<Int>(0)

    private static let lifetime: TimeInterval = 20 * 60
    private static let maxConcurrent = 3
    private static let timeout: Duration = .seconds(12)

    func venues(
        near coordinate: CLLocationCoordinate2D,
        category: VenueCategory,
        terms: [String],
        radius: CLLocationDistance,
        limit: Int
    ) async throws -> [Venue] {
        let key = Self.key(coordinate, category.rawValue, terms, radius)

        if let hit = fresh(key) { return Array(hit.prefix(limit)) }

        let task = shared(key) {
            try await self.throttled {
                try await self.underlying.venues(
                    near: coordinate, category: category, terms: terms,
                    radius: radius, limit: max(limit, 25)
                )
            }
        }

        do {
            let found = try await task.value
            store(found, for: key)
            return Array(found.prefix(limit))
        } catch {
            inFlight.withLock { $0[key] = nil }
            throw error
        }
    }

    func timeZone(at coordinate: CLLocationCoordinate2D) async -> TimeZone? {
        await underlying.timeZone(at: coordinate)
    }

    func places(
        matching query: String,
        near coordinate: CLLocationCoordinate2D,
        radius: CLLocationDistance,
        limit: Int
    ) async throws -> [Venue] {
        let key = Self.key(coordinate, "q:\(query.lowercased())", [], radius)
        if let hit = fresh(key) { return Array(hit.prefix(limit)) }

        let found = try await throttled {
            try await self.underlying.places(
                matching: query, near: coordinate, radius: radius, limit: max(limit, 20)
            )
        }
        store(found, for: key)
        return Array(found.prefix(limit))
    }

    private func throttled(_ work: @escaping @Sendable () async throws -> [Venue]) async throws -> [Venue] {
        await waitForSlot()
        defer { releaseSlot() }

        return try await withThrowingTaskGroup(of: [Venue].self) { group in
            group.addTask { try await work() }
            group.addTask {
                try await Task.sleep(for: Self.timeout)
                throw VenueServiceError.offline
            }
            let result = try await group.next()!
            group.cancelAll()
            return result
        }
    }

    private func waitForSlot() async {
        while active.withLock({ count in
            if count >= Self.maxConcurrent { return false }
            count += 1
            return true
        }) == false {
            try? await Task.sleep(for: .milliseconds(60))
        }
    }

    private func releaseSlot() {
        active.withLock { $0 = max(0, $0 - 1) }
    }

    private func fresh(_ key: String) -> [Venue]? {
        cache.withLock { store in
            guard let entry = store[key],
                  Date.now.timeIntervalSince(entry.stored) < Self.lifetime
            else { return nil }
            return entry.venues
        }
    }

    private func store(_ venues: [Venue], for key: String) {
        cache.withLock { $0[key] = Entry(stored: .now, venues: venues) }
        inFlight.withLock { $0[key] = nil }
    }

    private func shared(
        _ key: String,
        _ work: @escaping @Sendable () async throws -> [Venue]
    ) -> Task<[Venue], Error> {
        inFlight.withLock { running in
            if let existing = running[key] { return existing }
            let task = Task<[Venue], Error> { try await work() }
            running[key] = task
            return task
        }
    }

    private static func key(
        _ coordinate: CLLocationCoordinate2D,
        _ scope: String,
        _ terms: [String],
        _ radius: CLLocationDistance
    ) -> String {
        let lat = (coordinate.latitude * 1_000).rounded() / 1_000
        let lon = (coordinate.longitude * 1_000).rounded() / 1_000
        return "\(lat),\(lon)|\(scope)|\(terms.joined(separator: "+"))|\(Int(radius))"
    }
}
