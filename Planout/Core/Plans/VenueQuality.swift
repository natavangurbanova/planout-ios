//
//  VenueQuality.swift
//  Planout
//

import Foundation
import MapKit

nonisolated extension StopRole {
    var pointsOfInterest: Set<MKPointOfInterestCategory> {
        switch self {
        case .dinner: [.restaurant]
        case .bite: [.restaurant, .cafe, .foodMarket]
        case .coffee: [.cafe]
        case .dessert: [.restaurant, .cafe, .bakery]
        case .drinks: [.nightlife, .brewery, .winery, .distillery]
        case .music: [.musicVenue, .nightlife]
        case .activity:
            [.movieTheater, .theater, .museum, .planetarium, .bowling, .miniGolf, .amusementPark,
             .aquarium, .zoo, .goKart, .skating, .rockClimbing, .fairground]
        case .view, .walk: [.park, .beach, .landmark, .castle, .fortress, .nationalMonument]
        }
    }

    var substitutes: [StopRole] {
        switch self {
        case .dinner: [.bite]
        case .bite: [.dinner, .coffee]
        case .coffee: [.dessert, .walk]
        case .activity: [.walk, .dessert]
        case .view: [.walk, .coffee]
        case .walk: [.dessert, .activity]
        case .dessert: [.coffee, .walk]
        case .drinks: [.music, .dessert]
        case .music: [.drinks, .dessert]
        }
    }

    init?(hosting venue: Venue) {
        let likely: [StopRole] = [.dinner, .drinks, .music, .activity, .walk, .coffee, .dessert, .bite]
        guard let role = likely.first(where: { $0.accepts(venue) }) else { return nil }
        self = role
    }

    func accepts(_ venue: Venue) -> Bool {
        guard let raw = venue.pointOfInterest else { return false }
        return pointsOfInterest.contains(MKPointOfInterestCategory(rawValue: raw))
    }
}

nonisolated enum VenueQuality {

    private static let fastFood = [
        "mcdonald", "kfc", "burger king", "subway", "domino's", "dominos pizza", "pizza hut", "taco bell",
        "wendy's", "popeyes", "papa john", "little caesars", "jack in the box", "greggs", "leon ",
        "yoshinoya", "matsuya", "sukiya", "saizeriya", "nando's", "wimpy", "quick",
        "hard rock cafe", "tgi friday", "planet hollywood", "rainforest cafe",
    ]
    private static let chains = [
        "bella italia", "block house", "all bar one", "angus steakhouse", "pizza express", "pizzaexpress", "zizzi",
        "ask italian", "prezzo", "frankie & benny", "vapiano", "cheesecake factory", "olive garden", "applebee",
        "greene king", "wetherspoon", "slug & lettuce", "simmons", "o'neill's", "be at one", "revolution",
        "chili's", "red lobster", "ihop", "denny's", "outback steakhouse", "buffalo wild wings", "café rouge",
        "bill's", "hub ", "british pub hub", "espresso house", "espressolab",
    ]
    private static let coffeeChains = [
        "starbucks", "costa coffee", "dunkin", "tim hortons", "pret a manger", "caffè nero", "caffe nero",
        "mccafé", "mccafe", "doutor", "gloria jean",
    ]
    private static let unsuitable = [
        "gentlemen", "strip club", "striptease", "go-go", "escort", "casino", "headquarters", "car park",
        "parking", "cemetery", "playground", "dog park", "dog run", "şadlıq", "sadliq", "wedding", "banquet",
        "toy sarayı", "ziyafət", "tobacco", "liquor", "supermarket", "duty free",
    ]
    private static let smoking = ["hookah", "shisha", "nargile", "qəlyan", "cigar"]
    private static let lodging = ["hotel", "hostel", "apart", "suites", "otel"]

    static func isOffLimits(_ venue: Venue) -> Bool {
        let name = venue.name.lowercased()
        return unsuitable.contains(where: name.contains)
    }

    static func isSuitable(_ venue: Venue, for role: StopRole, brief: PlanBrief) -> Bool {
        let name = venue.name.lowercased()
        guard !isOffLimits(venue) else { return false }
        guard !role.feeds || !fastFood.contains(where: name.hasPrefix) else { return false }
        guard role.isLate || !smoking.contains(where: name.contains) else { return false }
        return true
    }

    static func score(_ venue: Venue, for role: StopRole, brief: PlanBrief) -> Double {
        var score = standing(of: venue)
        score -= min(venue.distance / brief.range.radius, 1) * (brief.range == .walk ? 0.35 : 0.2)
        return score
    }

    static func standing(of venue: Venue) -> Double {
        let name = venue.name.lowercased()
        var score = 0.0
        if venue.url != nil { score += 0.2 }
        if venue.phone != nil { score += 0.1 }
        if fastFood.contains(where: name.hasPrefix) || coffeeChains.contains(where: name.contains) { score -= 0.7 }
        if chains.contains(where: name.hasPrefix) { score -= 0.5 }
        if lodging.contains(where: name.contains) { score -= 0.4 }
        return score
    }

    static func worthShowing(_ venues: [Venue], at date: Date = .now, limit: Int) -> [Venue] {
        let ranked = venues.filter { !isOffLimits($0) }.sorted { lhs, rhs in
            let left = standing(of: lhs) + (OpeningHours.likelyOpen(lhs, arrivingAt: date, fallbackZone: .current) ? 0.5 : 0)
            let right = standing(of: rhs) + (OpeningHours.likelyOpen(rhs, arrivingAt: date, fallbackZone: .current) ? 0.5 : 0)
            return left == right ? lhs.distance < rhs.distance : left > right
        }
        return Array(ranked.prefix(limit))
    }

    static func preferringLinked(_ found: [ScoutedVenue]) -> [ScoutedVenue] {
        let linked = found.filter { $0.role == .walk || $0.role == .view || $0.venue.url != nil }
        return linked.count >= 3 ? linked : found
    }

    static func removingDuplicates(_ found: [ScoutedVenue]) -> [ScoutedVenue] {
        var kept: [ScoutedVenue] = []
        var names = Set<String>()
        for option in found {
            let key = option.venue.name.lowercased().filter(\.isLetter)
            if names.insert(key.isEmpty ? option.id : key).inserted { kept.append(option) }
        }
        return kept
    }
}
