//
//  CalendarExporter.swift
//  Planout
//

import CoreLocation
import EventKit

nonisolated enum CalendarExportError: Error, Equatable {
    case denied
    case failed
}

nonisolated struct CalendarExporter: Sendable {

    private static let reminderOffset: TimeInterval = -30 * 60
    private static let addedKey = "planout.calendarPlans"

    func isAdded(_ plan: EveningPlan) -> Bool {
        UserDefaults.standard.stringArray(forKey: Self.addedKey)?.contains(Self.fingerprint(of: plan)) ?? false
    }

    private func markAdded(_ plan: EveningPlan) {
        let stored = UserDefaults.standard.stringArray(forKey: Self.addedKey) ?? []
        UserDefaults.standard.set(Array((stored + [Self.fingerprint(of: plan)]).suffix(30)), forKey: Self.addedKey)
    }

    private static func fingerprint(of plan: EveningPlan) -> String {
        ([plan.id.uuidString] + plan.steps.map(\.id)).joined(separator: "|")
    }

    func add(_ plan: EveningPlan) async throws -> Int {
        let store = EKEventStore()
        let granted = (try? await store.requestWriteOnlyAccessToEvents()) ?? false
        guard granted else { throw CalendarExportError.denied }
        guard let calendar = store.defaultCalendarForNewEvents else { throw CalendarExportError.failed }

        let events = Self.events(for: plan, in: store, calendar: calendar)
        do {
            for event in events {
                try store.save(event, span: .thisEvent, commit: false)
            }
            try store.commit()
            markAdded(plan)
        } catch {
            store.reset()
            throw CalendarExportError.failed
        }
        return events.count
    }

    private static func events(for plan: EveningPlan, in store: EKEventStore, calendar: EKCalendar) -> [EKEvent] {
        plan.steps.enumerated().map { index, step in
            let event = EKEvent(eventStore: store)
            event.calendar = calendar
            event.title = "\(String(localized: step.activity.shortLabel)) · \(step.title)"
            event.startDate = step.suggestedTime
            event.endDate = plan.steps.indices.contains(index + 1)
                ? plan.steps[index + 1].suggestedTime
                : step.endTime
            event.timeZone = step.timeZone
            event.notes = notes(for: step, in: plan)

            if let venue = step.venue {
                let location = EKStructuredLocation(title: [venue.name, venue.address].compactMap { $0 }.joined(separator: ", "))
                location.geoLocation = CLLocation(latitude: venue.latitude, longitude: venue.longitude)
                event.structuredLocation = location
                event.url = venue.url
            }

            if index == 0 {
                event.addAlarm(EKAlarm(relativeOffset: reminderOffset))
            }
            return event
        }
    }

    private static func notes(for step: PlanStep, in plan: EveningPlan) -> String {
        let detail = step.why ?? step.suggestion ?? step.detail
        return [plan.title, detail, String(localized: "Planned with Planout")]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: "\n\n")
    }
}
