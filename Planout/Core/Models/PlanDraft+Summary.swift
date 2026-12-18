//
//  PlanDraft+Summary.swift
//  Planout
//

import Foundation

struct SummaryItem: Identifiable {
    let id: String
    let step: Screen
    var icon: Icon?
    let text: String
    var isQuote = false
}

extension PlanDraft {
    var summaryItems: [SummaryItem] {
        var items: [SummaryItem] = []
        if let company {
            let label = String(localized: company.label)
            items.append(SummaryItem(
                id: "who", step: .who, icon: company.icon,
                text: company == .friends || company == .family ? "\(label) · \(groupSize)" : label
            ))
        }
        if let mood {
            items.append(SummaryItem(id: "mood", step: .mood, icon: mood.icon, text: String(localized: mood.label)))
        }
        if nightIn {
            items.append(SummaryItem(id: "kind", step: .kind, icon: Icons.couch, text: String(localized: "A night in")))
        } else if !kinds.isEmpty {
            let labels = EveningKind.allCases.filter(kinds.contains).enumerated().map { index, kind in
                let label = String(localized: kind.label)
                return index == 0 ? label : label.lowercased()
            }
            let icon = EveningKind.allCases.first(where: kinds.contains)?.icon
            items.append(SummaryItem(id: "kind", step: .kind, icon: icon, text: labels.joined(separator: " + ")))
        }
        if !ownWords.isEmpty {
            items.append(SummaryItem(id: "words", step: .ownWords, text: "“\(ownWords)”", isQuote: true))
        }
        if !vibes.isEmpty {
            let labels = Vibe.allCases.filter(vibes.contains).map { String(localized: $0.label) }
            items.append(SummaryItem(id: "vibes", step: .kind, icon: Icons.sparkle, text: labels.joined(separator: " · ")))
        }
        if let exact {
            items.append(SummaryItem(id: "spend", step: .spend, text: BudgetText.exact(exact)))
        } else if let spend {
            items.append(SummaryItem(id: "spend", step: .spend, icon: spend.icon, text: String(localized: spend.label)))
        }
        if let range, !nightIn {
            items.append(SummaryItem(id: "range", step: .range, icon: range.icon, text: String(localized: range.shortLabel)))
        }
        return items
    }
}

extension PlanDraft {
    var timeLine: String {
        let day = EveningDay.label(for: start())
        let from = start().formatted(date: .omitted, time: .shortened)
        guard let end else { return String(localized: "\(day) · from \(from)") }
        return String(localized: "\(day) · \(from) – \(end.formatted(date: .omitted, time: .shortened))")
    }

    enum Day {
        case tonight, tomorrow, other
    }

    var day: Day {
        guard startTime != nil else { return .tonight }
        return start() == EveningDay.tomorrowEvening() && end == nil ? .tomorrow : .other
    }

    static func tonightLine(now: Date = .now, calendar: Calendar = .current) -> String {
        let from = PlanGenerator.firstStart(now: now, calendar: calendar).formatted(date: .omitted, time: .shortened)
        return PlanGenerator.isLateNight(now, calendar: calendar)
            ? String(localized: "Late spots only · from \(from)")
            : String(localized: "From \(from)")
    }

    static func tomorrowLine(now: Date = .now) -> String {
        let evening = EveningDay.tomorrowEvening(from: now)
        let day = evening.formatted(.dateTime.weekday(.wide).day().month(.abbreviated))
        return String(localized: "\(day) · from \(evening.formatted(date: .omitted, time: .shortened))")
    }
}
