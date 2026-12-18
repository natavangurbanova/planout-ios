//
//  EveningTimeViewModel.swift
//  Planout
//

import Foundation

@Observable
@MainActor
final class EveningTimeViewModel {
    var start = Date.now {
        didSet { carryEnd(from: oldValue) }
    }
    var end = Date.now
    var hasEnd = false
    var isPickingDate = false
    private(set) var dayOffset = 0

    var otherDays: Range<Date> {
        let calendar = Calendar.current
        let first = calendar.startOfDay(for: calendar.date(bySettingHour: 19, minute: 0, second: 0, of: EveningDay.evening(2)) ?? .now)
        return first..<(calendar.date(byAdding: .day, value: 11, to: first) ?? first)
    }

    var startRange: ClosedRange<Date> {
        range(for: dayOffset)
    }

    var endRange: ClosedRange<Date> {
        start.addingTimeInterval(3_600)...start.addingTimeInterval(10 * 3_600)
    }

    var pickedStart: Date {
        get { start }
        set { start = move(newValue, to: dayOffset) }
    }

    var pickedEnd: Date {
        get { end }
        set { end = following(newValue, after: start) }
    }

    var otherDay: Date {
        EveningDay.evening(max(dayOffset, 2))
    }

    var pickedDays: Set<DateComponents> {
        guard dayOffset >= 2 else { return [] }
        return [Calendar.current.dateComponents([.calendar, .era, .year, .month, .day], from: otherDay)]
    }

    func pickDays(_ days: Set<DateComponents>) {
        let added = days.subtracting(pickedDays).compactMap { Calendar.current.date(from: $0) }.first
        guard let added else {
            isPickingDate = false
            return
        }
        chooseOtherDay(added)
    }

    var dateChipLabel: String {
        dayOffset >= 2 ? otherDay.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)) : String(localized: "Pick a date")
    }

    init(draft: PlanDraft? = nil) {
        if let draft { load(from: draft) }
    }

    func load(from draft: PlanDraft) {
        dayOffset = max(0, EveningDay.offset(of: draft.start()))
        start = min(max(draft.start(), startRange.lowerBound), startRange.upperBound)
        end = draft.end ?? start.addingTimeInterval(3 * 3_600)
        hasEnd = draft.end != nil
    }

    func chooseDay(_ offset: Int) {
        dayOffset = offset
        start = move(offset > 0 && PlanGenerator.isLateNight(start, calendar: .current) ? evening(start) : start, to: offset)
    }

    private func carryEnd(from old: Date) {
        let moved = end.addingTimeInterval(start.timeIntervalSince(old))
        end = min(max(moved, endRange.lowerBound), endRange.upperBound)
    }

    func chooseOtherDay(_ date: Date) {
        let calendar = Calendar.current
        let evening = calendar.date(bySettingHour: 19, minute: 0, second: 0, of: date) ?? date
        chooseDay(EveningDay.offset(of: evening))
        isPickingDate = false
    }

    func apply(to draft: inout PlanDraft) {
        draft.setTime(start: start, end: hasEnd ? end : nil)
    }

    private func evening(_ date: Date) -> Date {
        Calendar.current.date(bySettingHour: 19, minute: 0, second: 0, of: date) ?? date
    }

    private func following(_ time: Date, after start: Date) -> Date {
        let calendar = Calendar.current
        let parts = calendar.dateComponents([.hour, .minute], from: time)
        var placed = calendar.date(bySettingHour: parts.hour ?? 0, minute: parts.minute ?? 0, second: 0, of: start) ?? time
        if placed <= start { placed = calendar.date(byAdding: .day, value: 1, to: placed) ?? placed }
        return min(max(placed, endRange.lowerBound), endRange.upperBound)
    }

    private func range(for offset: Int) -> ClosedRange<Date> {
        guard offset > 0 else { return earliest...latest }
        let base = EveningDay.evening(offset)
        return base.addingTimeInterval(10 * 3_600)...base.addingTimeInterval(28 * 3_600)
    }

    private func move(_ date: Date, to offset: Int) -> Date {
        let calendar = Calendar.current
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        let hour = parts.hour ?? 19
        let day = EveningDay.evening(hour < EveningDay.rolloverHour ? offset + 1 : offset)
        let moved = calendar.date(bySettingHour: hour, minute: parts.minute ?? 0, second: 0, of: day) ?? date
        let bounds = range(for: offset)
        return min(max(moved, bounds.lowerBound), bounds.upperBound)
    }

    private var earliest: Date {
        let now = Date.now
        let minute = Calendar.current.component(.minute, from: now)
        return Calendar.current.date(byAdding: .minute, value: (5 - minute % 5) % 5, to: now) ?? now
    }

    private var latest: Date {
        let closing = EveningDay.start(of: .now).addingTimeInterval(Double(24 + EveningDay.rolloverHour) * 3_600)
        return max(closing.addingTimeInterval(-3_600), earliest.addingTimeInterval(3_600))
    }
}
