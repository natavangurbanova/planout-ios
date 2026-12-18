//
//  PlaceLinks.swift
//  Planout
//

import Foundation

nonisolated struct PlaceLinks: Codable, Equatable, Sendable {
    var website: URL?
    var instagram: URL?
    var facebook: URL?

    var social: URL? { instagram ?? facebook }
    var socialIsInstagram: Bool { instagram != nil }

    init(website: URL? = nil, instagram: URL? = nil, facebook: URL? = nil) {
        self.website = website
        self.instagram = instagram
        self.facebook = facebook
    }

    init(link: URL) {
        switch Self.kind(of: link) {
        case .instagram: instagram = link
        case .facebook: facebook = link
        case .website: website = link
        }
    }

    func filling(from other: PlaceLinks) -> PlaceLinks {
        PlaceLinks(
            website: website ?? other.website,
            instagram: instagram ?? other.instagram,
            facebook: facebook ?? other.facebook
        )
    }

    static func found(in page: String, base: URL) -> PlaceLinks {
        var links = PlaceLinks()
        for match in page.matches(of: /href\s*=\s*["']([^"']+)["']/.ignoresCase()) {
            guard let url = URL(string: String(match.output.1).replacing("&amp;", with: "&"), relativeTo: base)?.absoluteURL else { continue }
            switch kind(of: url) {
            case .instagram where links.instagram == nil:
                links.instagram = profile(url, skipping: instagramPaths, host: "www.instagram.com")
            case .facebook where links.facebook == nil:
                links.facebook = profile(url, skipping: facebookPaths, host: "www.facebook.com")
            default:
                break
            }
            if links.instagram != nil, links.facebook != nil { break }
        }
        return links
    }

    private enum Kind { case website, instagram, facebook }

    private static let instagramPaths: Set<String> = ["p", "reel", "reels", "explore", "accounts", "stories", "tv", "about", "legal", "developer"]
    private static let facebookPaths: Set<String> = ["sharer", "sharer.php", "share", "share.php", "plugins", "dialog", "tr", "login", "help", "policies", "privacy", "legal", "watch", "hashtag", "photo", "photo.php", "events", "groups"]

    private static func kind(of url: URL) -> Kind {
        let host = url.host()?.lowercased() ?? ""
        if host == "instagram.com" || host.hasSuffix(".instagram.com") || host == "instagr.am" { return .instagram }
        if host == "facebook.com" || host.hasSuffix(".facebook.com") || host == "fb.com" || host == "fb.me" { return .facebook }
        return .website
    }

    private static func profile(_ url: URL, skipping paths: Set<String>, host: String) -> URL? {
        let parts = url.pathComponents.filter { $0 != "/" }
        guard let first = parts.first, !paths.contains(first.lowercased()) else { return nil }
        if first.lowercased() == "profile.php" {
            guard let query = url.query(), query.contains("id=") else { return nil }
            return URL(string: "https://\(host)/profile.php?\(query)")
        }
        if first.lowercased() == "pages", parts.count >= 2 {
            return URL(string: "https://\(host)/\(parts.prefix(3).joined(separator: "/"))")
        }
        return URL(string: "https://\(host)/\(first)")
    }
}
