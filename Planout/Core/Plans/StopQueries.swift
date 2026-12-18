//
//  StopQueries.swift
//  Planout
//

import Foundation

nonisolated enum StopQueries {

    static func terms(for role: StopRole, brief: PlanBrief) -> [String] {
        switch role {
        case .dinner: dinner(for: brief)
        case .bite: brief.vibes.contains(.vegetarian) ? ["vegetarian", "cafe"] : ["street food", "cafe"]
        case .coffee: brief.vibes.contains(.quiet) ? ["tea", "coffee"] : ["coffee"]
        case .dessert: ["dessert"]
        case .drinks: drinks(for: brief)
        case .music: ["jazz", "live music"]
        case .activity: activity(for: brief)
        case .view: ["landmark", "viewpoint"]
        case .walk: ["things to do", "park"]
        }
    }

    static func fallback(for role: StopRole) -> [String] {
        switch role {
        case .dinner: ["restaurant"]
        case .bite: ["restaurant"]
        case .coffee, .dessert: ["coffee"]
        case .drinks: ["bar", "pub"]
        case .music: ["nightclub", "bar"]
        case .activity: ["cinema", "bowling", "theatre"]
        case .view, .walk: ["landmark", "park", "promenade"]
        }
    }

    private static func dinner(for brief: PlanBrief) -> [String] {
        if brief.vibes.contains(.vegetarian) { return ["vegetarian restaurant"] }
        if brief.company == .family || brief.vibes.contains(.familyFriendly) { return ["restaurant", "pizza"] }
        switch brief.spend {
        case .treat: return ["restaurant", "steakhouse"]
        case .easy: return ["restaurant", "noodles"]
        default: return brief.mood == .romantic ? ["restaurant", "italian restaurant"] : ["restaurant", "bistro"]
        }
    }

    private static func drinks(for brief: PlanBrief) -> [String] {
        if brief.vibes.contains(.rooftop) { return ["rooftop bar"] }
        if brief.vibes.contains(.quiet) || brief.vibes.contains(.cosy) || brief.mood == .romantic {
            return ["wine bar", "cocktail bar"]
        }
        if brief.company == .friends, brief.spend == .easy { return ["pub"] }
        return ["cocktail bar"]
    }

    private static func activity(for brief: PlanBrief) -> [String] {
        switch (brief.company, brief.mood) {
        case (.family, _): ["bowling", "cinema"]
        case (_, .romantic), (_, .relaxed), (_, .tired): ["cinema", "theatre"]
        default: ["bowling", "cinema"]
        }
    }
}
