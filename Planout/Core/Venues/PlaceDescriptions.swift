//
//  PlaceDescriptions.swift
//  Planout
//

import Foundation
import Observation

nonisolated enum DescriptionConfig {
    static let endpoint = ""
    static let appToken = ""

    static var isConfigured: Bool { !endpoint.isEmpty && !appToken.isEmpty }
}

nonisolated struct PlaceDescription: Codable, Sendable, Equatable {
    let text: String
    let source: URL?

    var sourceHost: String? {
        source?.host()?.replacingOccurrences(of: "www.", with: "")
    }
}

@Observable
@MainActor
final class PlaceDescriptionStore {
    enum State: Equatable {
        case loading
        case ready(PlaceDescription)
        case unavailable
    }

    private(set) var states: [String: State] = [:]
    private var inFlight: [String: Task<Void, Never>] = [:]
    private var retryable: Set<String> = []

    init() {
        for (id, description) in Self.readDisk() {
            states[id] = .ready(description)
        }
    }

    func state(for venue: Venue) -> State? {
        DescriptionConfig.isConfigured ? states[venue.id] : .unavailable
    }

    func load(_ venue: Venue) {
        guard DescriptionConfig.isConfigured, inFlight[venue.id] == nil,
              states[venue.id] == nil || retryable.contains(venue.id)
        else { return }
        retryable.remove(venue.id)

        states[venue.id] = .loading
        inFlight[venue.id] = Task { [weak self] in
            let fetched: PlaceDescription??
            do { fetched = try await Self.fetch(venue) } catch { fetched = nil }
            guard let self else { return }
            inFlight[venue.id] = nil
            switch fetched {
            case .some(.some(let description)):
                states[venue.id] = .ready(description)
                writeDisk()
            case .some(.none):
                states[venue.id] = .unavailable
            case .none:
                states[venue.id] = .unavailable
                retryable.insert(venue.id)
            }
        }
    }

    private nonisolated struct Request: Encodable {
        let id: String
        let name: String
        let category: String
        let address: String?
        let website: String?
        let language: String
    }

    private nonisolated struct Response: Decodable {
        let description: String?
        let source: URL?
    }

    private nonisolated static func fetch(_ venue: Venue) async throws -> PlaceDescription? {
        guard let url = URL(string: DescriptionConfig.endpoint) else { return nil }

        let body = Request(
            id: venue.id,
            name: venue.name,
            category: venue.category.rawValue,
            address: venue.address,
            website: venue.url?.absoluteString,
            language: Bundle.main.preferredLocalizations.first ?? "en"
        )

        var request = URLRequest(url: url, timeoutInterval: 60)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(DescriptionConfig.appToken, forHTTPHeaderField: "X-Planout-Token")
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let status = (response as? HTTPURLResponse)?.statusCode else { throw URLError(.badServerResponse) }
        guard status == 200 else {
            if status >= 500 { throw URLError(.badServerResponse) }
            return nil
        }

        let reply = try JSONDecoder().decode(Response.self, from: data)
        guard let text = reply.description, !text.isEmpty else { return nil }
        return PlaceDescription(text: text, source: reply.source)
    }

    private static let fileURL = URL.cachesDirectory.appending(path: "place-descriptions.json")
    private static let diskLimit = 400

    private static func readDisk() -> [String: PlaceDescription] {
        guard let data = try? Data(contentsOf: fileURL) else { return [:] }
        return (try? JSONDecoder().decode([String: PlaceDescription].self, from: data)) ?? [:]
    }

    private func writeDisk() {
        var ready: [String: PlaceDescription] = [:]
        for (id, state) in states {
            if case .ready(let description) = state { ready[id] = description }
        }
        let trimmed = Dictionary(uniqueKeysWithValues: ready.prefix(Self.diskLimit).map { ($0.key, $0.value) })
        let url = Self.fileURL
        Task.detached(priority: .utility) {
            if let data = try? JSONEncoder().encode(trimmed) {
                try? data.write(to: url, options: .atomic)
            }
        }
    }
}
