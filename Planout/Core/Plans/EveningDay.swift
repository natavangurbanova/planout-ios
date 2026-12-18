//
//  EveningDay.swift
//  Planout
//

import Foundation

nonisolated enum EveningDay {
    static let rolloverHour = 5

    static func start(of date: Date, calendar: Calendar = .current) -> Date {
        let shifted = calendar.date(byAdding: .hour, value: -rolloverHour, to: date) ?? date
        return calendar.startOfDay(for: shifted)
    }

    static func offset(of date: Date, from now: Date = .now, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: start(of: now, calendar: calendar), to: start(of: date, calendar: calendar)).day ?? 0
    }

    static func evening(_ offset: Int, from now: Date = .now, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: offset, to: start(of: now, calendar: calendar)) ?? now
    }

    static func tomorrowEvening(from now: Date = .now, calendar: Calendar = .current) -> Date {
        let tomorrow = evening(1, from: now, calendar: calendar)
        return calendar.date(bySettingHour: 19, minute: 0, second: 0, of: tomorrow) ?? tomorrow
    }

    static func label(for date: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        switch offset(of: date, from: now, calendar: calendar) {
        case ...0: String(localized: "Tonight")
        case 1: String(localized: "Tomorrow")
        default: date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        }
    }

    static func place(_ time: Date, in range: ClosedRange<Date>, calendar: Calendar = .current) -> Date {
        let parts = calendar.dateComponents([.hour, .minute], from: time)
        var placed = calendar.date(
            bySettingHour: parts.hour ?? 0, minute: parts.minute ?? 0, second: 0, of: range.lowerBound
        ) ?? time
        if placed < range.lowerBound { placed = calendar.date(byAdding: .day, value: 1, to: placed) ?? placed }
        return min(max(placed, range.lowerBound), range.upperBound)
    }

    static func sameClockTime(_ date: Date, in destination: Calendar, from device: Calendar = .current) -> Date {
        let parts = device.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        return destination.date(from: parts) ?? date
    }
}
