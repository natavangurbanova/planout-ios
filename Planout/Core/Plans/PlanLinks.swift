//
//  PlanLinks.swift
//  Planout
//

import Foundation

nonisolated enum PlanLinkError: Error, Equatable {
    case notFound
    case offline
    case unavailable
}

nonisolated struct PlanLinkClient: Sendable {
    var session: URLSession = .shared

    func link(for plan: EveningPlan) async throws -> URL {
        let key = plan.linkKey
        if let cached = await PlanLinkCache.shared.url(for: key) { return cached }
        let reply: Reply = try await PlannerClient(session: session).send(plan.forSharing, to: "share")
        guard let url = URL(string: reply.url) else { throw PlanLinkError.unavailable }
        await PlanLinkCache.shared.store(url, for: key)
        return url
    }

    func plan(id: String) async throws -> EveningPlan {
        guard let endpoint = PlannerConfig.endpoint else { throw PlanLinkError.unavailable }
        var request = URLRequest(url: endpoint.appending(path: "share/\(id)"), timeoutInterval: 20)
        request.setValue(PlannerConfig.appToken, forHTTPHeaderField: "x-planout-token")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError where error.code == .notConnectedToInternet || error.code == .networkConnectionLost {
            throw PlanLinkError.offline
        }

        switch (response as? HTTPURLResponse)?.statusCode {
        case 200:
            var plan = try JSONDecoder().decode(EveningPlan.self, from: data)
            plan.measuredFromYou = false
            return plan
        case 404:
            throw PlanLinkError.notFound
        default:
            throw PlanLinkError.unavailable
        }
    }

    static func id(in url: URL) -> String? {
        let parts = url.pathComponents
        guard url.host() == PlannerConfig.endpoint?.host(), parts.count == 3, parts[1] == "p" else { return nil }
        let id = parts[2]
        guard (6...16).contains(id.count), id.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) else { return nil }
        return id
    }

    nonisolated private struct Reply: Decodable, Sendable {
        let url: String
    }
}

private actor PlanLinkCache {
    static let shared = PlanLinkCache()
    private var links: [String: URL] = [:]

    func url(for key: String) -> URL? { links[key] }
    func store(_ url: URL, for key: String) { links[key] = url }
}
