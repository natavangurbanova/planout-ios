//
//  EveningBlueprint.swift
//  Planout
//

import Foundation

nonisolated enum StopRole: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case coffee, view, bite, dinner, activity, walk, dessert, drinks, music

    var id: String { rawValue }

    var label: LocalizedStringResource {
        switch self {
        case .coffee: "Coffee or tea"
        case .view: "A view"
        case .bite: "A bite"
        case .dinner: "Dinner"
        case .activity: "Something to do"
        case .walk: "A walk"
        case .dessert: "Something sweet"
        case .drinks: "Drinks"
        case .music: "Music"
        }
    }

    var icon: Icon {
        switch self {
        case .coffee: Icons.cup
        case .view: Icons.sunset
        case .bite: Icons.noodle
        case .dinner: Icons.dine
        case .activity: Icons.film
        case .walk: Icons.walk
        case .dessert: Icons.sweet
        case .drinks: Icons.wine
        case .music: Icons.music
        }
    }

    var phrase: LocalizedStringResource {
        switch self {
        case .coffee: "something warm"
        case .view: "a view"
        case .bite: "a bite"
        case .dinner: "dinner"
        case .activity: "some fun"
        case .walk: "a walk"
        case .dessert: "something sweet"
        case .drinks: "drinks"
        case .music: "music"
        }
    }

    var minutes: Int {
        switch self {
        case .coffee, .dessert: 50
        case .view, .walk: 45
        case .bite: 60
        case .dinner, .activity, .music: 90
        case .drinks: 75
        }
    }

    var activity: PlanActivity {
        switch self {
        case .coffee, .dessert, .drinks: .drinks
        case .view, .walk: .walk
        case .bite, .dinner: .dinner
        case .activity: .culture
        case .music: .music
        }
    }

    var feeds: Bool { self == .dinner || self == .bite }
    var isFree: Bool { self == .view || self == .walk }
    var isLate: Bool { self == .drinks || self == .music }
}

nonisolated enum EveningLength: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case one, two, full

    var id: String { rawValue }

    var label: LocalizedStringResource {
        switch self {
        case .one: "One place"
        case .two: "Two stops"
        case .full: "Full evening"
        }
    }

    var stops: Int {
        switch self {
        case .one: 1
        case .two: 2
        case .full: 3
        }
    }
}

nonisolated struct BlueprintSlot: Hashable, Sendable, Identifiable {
    let role: StopRole
    let start: Date

    var id: StopRole { role }
    var end: Date { start.addingTimeInterval(Double(role.minutes) * 60) }
}

nonisolated struct EveningBlueprint: Hashable, Sendable {
    let slots: [BlueprintSlot]

    static let travel: TimeInterval = 15 * 60
    private static let closing = 26 * 60 + 30
    private static let lunchEnds = 14 * 60 + 30
    private static let dinnerOpens = 17 * 60 + 30
    private static let nightcapOpens = 20 * 60

    init(brief: PlanBrief, start: Date, calendar: Calendar, isWet: Bool = false, including required: StopRole? = nil) {
        let minute = Self.minute(of: start, calendar: calendar)
        let roles = if let shape = brief.shape, !shape.isEmpty {
            Self.shaped(shape, including: required)
        } else if minute >= 22 * 60 {
            Self.lateRoles(for: brief, including: required)
        } else {
            Self.roles(for: brief, from: minute, isWet: isWet, including: required)
        }
        slots = Self.schedule(roles, from: start, minute: minute, end: brief.end, fixed: brief.stopTimes)
    }

    func timeRange(at index: Int) -> ClosedRange<Date>? {
        guard index > 0, slots.indices.contains(index) else { return nil }
        let earliest = slots[index - 1].end
        return earliest...earliest.addingTimeInterval(6 * 3_600)
    }

    init(draft: PlanDraft, around venue: Venue? = nil, now: Date = .now, calendar: Calendar = .current) {
        self.init(
            brief: PlanBrief(draft: draft), start: draft.start(now: now, calendar: calendar), calendar: calendar,
            including: venue.flatMap { StopRole(hosting: $0) }
        )
    }

    private static func shaped(_ shape: [StopRole], including required: StopRole?) -> [StopRole] {
        guard let required, !shape.contains(required) else { return shape }
        let others = required.feeds ? shape.filter { !$0.feeds } : shape
        return ordered([required] + others.prefix(PlanDraft.maxStops - 1), startsEarly: false)
    }

    private static func minute(of date: Date, calendar: Calendar) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        let minute = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        return minute < EveningDay.rolloverHour * 60 ? minute + 24 * 60 : minute
    }

    private static func lateRoles(for brief: PlanBrief, including required: StopRole?) -> [StopRole] {
        let wantsFood = brief.kinds.contains(.dinner) || brief.kinds.contains(.bite)
        let roles: [StopRole] = if brief.company == .family {
            [.dinner]
        } else if wantsFood {
            [.dinner, .drinks]
        } else {
            [.drinks, .music]
        }
        let limit = brief.length == .one || brief.isLastStop ? 1 : 2
        guard let required else { return Array(roles.prefix(limit)) }
        return ordered(Array(([required] + roles.filter { $0 != required }).prefix(limit)), startsEarly: false)
    }

    private static func roles(for brief: PlanBrief, from minute: Int, isWet: Bool, including required: StopRole?) -> [StopRole] {
        var chosen = asked(for: brief)
        if let required {
            chosen.removeAll { $0 == required || required.feeds && $0.feeds }
            chosen.insert(required, at: 0)
        }
        let wanted = max(brief.length.stops, min(chosen.count, 3))

        for role in extras(for: brief, from: minute, isWet: isWet) {
            guard chosen.count < wanted else { break }
            guard !chosen.contains(role), allows(role, alongside: chosen, brief: brief) else { continue }
            chosen.append(role)
        }
        if brief.length == .one { chosen = Array(chosen.prefix(1)) }
        return ordered(Array(chosen.prefix(3)), startsEarly: minute < dinnerOpens)
    }

    private static func asked(for brief: PlanBrief) -> [StopRole] {
        let priority: [EveningKind] = [.dinner, .activity, .drinks, .chill, .bite]
        var roles: [StopRole] = priority.filter(brief.kinds.contains).compactMap { kind in
            switch kind {
            case .dinner: .dinner
            case .bite: .bite
            case .drinks: brief.company == .family ? .dessert : .drinks
            case .chill: .coffee
            case .activity: .activity
            case .surprise: nil
            }
        }
        if roles.contains(.dinner) { roles.removeAll { $0 == .bite } }
        if brief.vibes.contains(.liveMusic), brief.company != .family { roles.append(.music) }
        if brief.vibes.contains(.outdoors) { roles.append(.walk) }
        if brief.vibes.contains(.rooftop), brief.company != .family, !roles.contains(.drinks) { roles.append(.drinks) }
        guard !roles.contains(where: \.feeds), brief.kinds.isEmpty || brief.kinds.contains(.surprise) else { return roles }
        return brief.isFree ? roles : [.dinner] + roles
    }

    private static func extras(for brief: PlanBrief, from minute: Int, isWet: Bool) -> [StopRole] {
        if brief.isFree { return [.view, .walk, .coffee] }
        if minute < lunchEnds - 60 { return [.activity] + (isWet ? [] : [.walk]) + [.coffee] }
        if brief.kinds == [.drinks] { return (isWet ? [] : [.walk]) + [.music, .dessert] }
        let air: [StopRole] = isWet ? [] : [.walk]
        let late: [StopRole] = minute < dinnerOpens ? [.activity] : []
        let rest: [StopRole] = switch (brief.company, brief.mood) {
        case (.family, .energetic): [.activity, .dessert]
        case (.family, _): air + [.dessert, .activity]
        case (_, .tired): [.dessert] + air
        case (_, .relaxed): air + [.dessert, .drinks]
        case (_, .romantic): air + [.drinks, .dessert]
        case (_, .energetic): [.activity, .drinks] + air
        case (_, .social): [.drinks, .music] + air
        case (_, .celebratory): [.drinks, .music, .dessert]
        }
        let food: [StopRole] = brief.kinds.contains(.activity) ? [.bite] : []
        return food + late + rest + [.bite]
    }

    private static func allows(_ role: StopRole, alongside chosen: [StopRole], brief: PlanBrief) -> Bool {
        switch role {
        case .dessert: !chosen.contains(.coffee)
        case .coffee: !chosen.contains(.dessert)
        case .bite, .dinner: !chosen.contains(where: \.feeds) && !brief.kinds.contains(.chill)
        case .walk: !chosen.contains(.view) || brief.isFree
        case .drinks, .music: !brief.kinds.contains(.chill)
        default: true
        }
    }

    private static func ordered(_ roles: [StopRole], startsEarly: Bool) -> [StopRole] {
        let order: [StopRole] = startsEarly
            ? [.activity, .coffee, .view, .walk, .bite, .dinner, .dessert, .drinks, .music]
            : [.bite, .dinner, .activity, .view, .walk, .coffee, .dessert, .drinks, .music]
        return roles.sorted { order.firstIndex(of: $0)! < order.firstIndex(of: $1)! }
    }

    private static func schedule(
        _ roles: [StopRole], from start: Date, minute: Int, end: Date?, fixed: [StopRole: Date]
    ) -> [BlueprintSlot] {
        var slots: [BlueprintSlot] = []
        var offset = 0
        for role in roles {
            if role == .dinner, (lunchEnds..<dinnerOpens).contains(minute + offset), !slots.isEmpty {
                offset = min(dinnerOpens + 30 - minute, offset + 90)
            }
            if role.isLate, minute + offset < nightcapOpens - 120, !slots.isEmpty {
                offset = min(nightcapOpens - minute, offset + 60)
            }
            if let time = fixed[role], let previous = slots.last {
                let wanted = Int(time.timeIntervalSince(start) / 60)
                let earliest = Int(previous.end.timeIntervalSince(start) / 60)
                offset = max(wanted, earliest)
            }
            let slot = BlueprintSlot(role: role, start: start.addingTimeInterval(Double(offset) * 60))
            guard slots.isEmpty || minute + offset + role.minutes <= closing else { break }
            if let end, !slots.isEmpty, slot.start.addingTimeInterval(30 * 60) > end { break }
            slots.append(slot)
            offset += role.minutes + Int(travel / 60)
        }
        return slots
    }
}
