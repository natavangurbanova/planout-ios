//
//  StopRole+Reason.swift
//  Planout
//

import Foundation

nonisolated extension StopRole {
    func reason(company: CompanyType, mood: MoodType) -> LocalizedStringResource {
        switch self {
        case .dinner: dinnerReason(company: company, mood: mood)
        case .bite: "Something quick and good, so the evening isn't all about the table."
        case .coffee: "Somewhere warm to sit and talk, with nowhere to be."
        case .view: "Best as the light goes. Stay for ten minutes or an hour."
        case .activity: company == .family
            ? "Something everyone can join in with, whatever their age."
            : "Something to do together, so the conversation starts itself."
        case .walk: company == .solo
            ? "A slow loop on foot to let the day go."
            : "A bit of air between stops. Often the part you remember."
        case .dessert: company == .family
            ? "The promise that gets everyone through dinner."
            : "One sweet thing to share before you decide whether to stay out."
        case .drinks: drinksReason(company: company, mood: mood)
        case .music: "Let the last hour look after itself. Check who's playing before you go."
        }
    }

    private func dinnerReason(company: CompanyType, mood: MoodType) -> LocalizedStringResource {
        switch (company, mood) {
        case (.solo, _): "A proper meal at a table, just for you."
        case (.family, _): "Feed everyone first and the rest of the evening goes easier."
        case (.friends, _): "Get everyone round one table before the night splits up."
        case (_, .celebratory): "Make this the centre of it. Order well and take your time."
        case (_, .tired): "Sit down, be looked after, and let someone else cook."
        default: "Start slowly, with a table for two and nothing to rush to."
        }
    }

    private func drinksReason(company: CompanyType, mood: MoodType) -> LocalizedStringResource {
        switch (company, mood) {
        case (.solo, _): "A seat at the bar and one good drink."
        case (.friends, _), (_, .social): "Close enough that nobody peels off on the way."
        case (_, .celebratory): "Time for the toast."
        default: "One drink, close together, to finish the conversation."
        }
    }
}
