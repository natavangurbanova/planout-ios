//
//  ProfileStats.swift
//  Planout
//

import Foundation

struct ProfileStats {
    let evenings: [SavedPlan]
    let plansThisMonth: Int
    let favoriteMood: MoodType?
    let topActivity: PlanActivity?
    let streak: Int
    let remainingFree: Int

    init(plans: [SavedPlan], now: Date = .now, calendar: Calendar = .current) {
        var seen = Set<Date>()
        let kept = plans.filter { plan in
            guard let date = plan.acceptedAt else { return false }
            return seen.insert(EveningDay.start(of: date, calendar: calendar)).inserted
        }
        evenings = kept

        let month = calendar.dateInterval(of: .month, for: now)
        plansThisMonth = kept.filter { month?.contains($0.acceptedAt ?? $0.createdAt) ?? false }.count

        favoriteMood = Self.mostCommon(kept.map(\.mood))
        topActivity = Self.mostCommon(kept.map(\.activity))
        streak = Self.streak(of: kept.compactMap(\.acceptedAt), now: now, calendar: calendar)

        remainingFree = max(0, PlanLibrary.freeLimit - plans.count)
    }

    private static func mostCommon<T: Hashable>(_ values: [T]) -> T? {
        let counts = Dictionary(values.map { ($0, 1) }, uniquingKeysWith: +)
        return values.max { counts[$0, default: 0] < counts[$1, default: 0] }
    }

    private static func streak(of dates: [Date], now: Date, calendar: Calendar) -> Int {
        let days = Set(dates.map { EveningDay.start(of: $0, calendar: calendar) })
        var day = EveningDay.start(of: now, calendar: calendar)

        if !days.contains(day) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day) else { return 0 }
            day = yesterday
        }

        var count = 0
        while days.contains(day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }
}
