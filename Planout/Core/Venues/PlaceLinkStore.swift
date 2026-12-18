//
//  PlaceLinkStore.swift
//  Planout
//

import CryptoKit
import Foundation

@Observable
@MainActor
final class PlaceLinkStore {

    private(set) var links: [String: PlaceLinks] = [:]

    @ObservationIgnored private var attempted: Set<String> = []

    func links(for venue: Venue) -> PlaceLinks? {
        links[venue.id]
    }

    func load(_ venue: Venue) async {
        guard let link = venue.url, !attempted.contains(venue.id) else { return }
        attempted.insert(venue.id)
        let own = PlaceLinks(link: link)
        links[venue.id] = own
        guard own.website != nil else { return }

        let key = PlaceLinkCache.key(for: link)
        if let stored = await PlaceLinkCache.read(key) {
            links[venue.id] = own.filling(from: stored)
            return
        }
        guard let found = await PlacePage.socialLinks(at: link) else {
            attempted.remove(venue.id)
            return
        }
        await PlaceLinkCache.store(found, as: key)
        links[venue.id] = own.filling(from: found)
    }
}

nonisolated enum PlacePage {

    private static let agent = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"
    private static let pageLimit = 400_000

    @concurrent
    static func socialLinks(at link: URL) async -> PlaceLinks? {
        var request = URLRequest(url: link, timeoutInterval: 10)
        request.setValue(agent, forHTTPHeaderField: "User-Agent")
        request.setValue("text/html", forHTTPHeaderField: "Accept")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200
        else { return nil }
        let page = String(decoding: data.prefix(pageLimit), as: UTF8.self)
        return PlaceLinks.found(in: page, base: response.url ?? link)
    }
}

nonisolated enum PlaceLinkCache {

    static func key(for link: URL) -> String {
        SHA256.hash(data: Data(link.absoluteString.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    @concurrent
    static func read(_ key: String) async -> PlaceLinks? {
        guard let data = FileManager.default.contents(atPath: fileURL(key).path) else { return nil }
        return try? JSONDecoder().decode(PlaceLinks.self, from: data)
    }

    @concurrent
    static func store(_ links: PlaceLinks, as key: String) async {
        guard let data = try? JSONEncoder().encode(links) else { return }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? data.write(to: fileURL(key), options: .atomic)
    }

    private static var folder: URL {
        URL.cachesDirectory.appending(path: "PlaceLinks", directoryHint: .isDirectory)
    }

    private static func fileURL(_ key: String) -> URL {
        folder.appending(path: "\(key).json")
    }
}
