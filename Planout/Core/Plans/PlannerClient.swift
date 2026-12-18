//
//  PlannerClient.swift
//  Planout
//

import Foundation

nonisolated enum PlannerConfig {
    static let endpoint = URL(string: "")
    static let appToken = ""

    static var isConfigured: Bool { endpoint != nil && !appToken.isEmpty }
}

nonisolated enum AIConsent: String, Sendable {
    case undecided, granted, declined

    static let storageKey = "planout.aiConsent"

    static var current: AIConsent {
        get { UserDefaults.standard.string(forKey: storageKey).flatMap(AIConsent.init(rawValue:)) ?? .undecided }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: storageKey) }
    }
}

nonisolated enum PlannerError: Error, Equatable {
    case freeLimit
    case dailyLimit
    case offline
    case noMatch([PlannerSuggestion])
    case unavailable
}

nonisolated struct PlannerSuggestion: Decodable, Equatable, Sendable {
    let kind: String
    let label: String
    let value: Double?
}

nonisolated struct PlannerRequest: Encodable, Sendable {
    var v = 2
    let userID: String
    let locale: String
    let brief: String
    let when: String
    let weather: String?
    let stops: [PlannerSlot]
}

nonisolated struct PlannerSlot: Encodable, Sendable {
    let slot: String
    let time: String
    let options: [String]
}

nonisolated struct PlannerResponse: Decodable, Sendable {
    let plan: PlannerPlan
    let remainingFree: Int?
}

nonisolated struct PlannerPlan: Decodable, Sendable {
    let title: String
    let summary: String
    let fits: Bool
    let stops: [PlannerStop]
}

nonisolated struct PlannerStop: Decodable, Sendable {
    let id: String
    let why: String
    let cost: Double
}

nonisolated struct PlannerClient: Sendable {
    var session: URLSession = .shared

    func plan(_ request: PlannerRequest) async throws -> PlannerResponse {
        try await send(request, to: "plan")
    }

    func send<Request: Encodable & Sendable, Reply: Decodable & Sendable>(
        _ request: Request, to path: String
    ) async throws -> Reply {
        guard let endpoint = PlannerConfig.endpoint else { throw PlannerError.unavailable }

        var urlRequest = URLRequest(url: endpoint.appending(path: path), timeoutInterval: 35)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue(PlannerConfig.appToken, forHTTPHeaderField: "x-planout-token")
        urlRequest.httpBody = try JSONEncoder().encode(request)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch let error as URLError where Self.offlineCodes.contains(error.code) {
            throw PlannerError.offline
        }

        switch (response as? HTTPURLResponse)?.statusCode {
        case 200:
            return try JSONDecoder().decode(Reply.self, from: data)
        case 429:
            let body = try? JSONDecoder().decode(ErrorBody.self, from: data)
            throw body?.error == "daily_limit" ? PlannerError.dailyLimit : PlannerError.freeLimit
        case 422:
            let body = try? JSONDecoder().decode(ErrorBody.self, from: data)
            throw PlannerError.noMatch(body?.suggestions ?? [])
        default:
            throw PlannerError.unavailable
        }
    }

    private static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff,
    ]

    nonisolated private struct ErrorBody: Decodable {
        let error: String
        let suggestions: [PlannerSuggestion]?
    }
}
