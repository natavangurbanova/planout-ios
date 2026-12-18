//
//  PlanDraft+Editing.swift
//  Planout
//

import Foundation

extension PlanDraft {
    var isGroup: Bool {
        company == .friends || company == .family
    }

    var isLastStop: Bool {
        !nightIn && kinds == [.drinks]
    }

    mutating func choose(_ company: CompanyType) {
        self.company = company
        if let mood, !MoodType.choices(for: company).contains(mood) { self.mood = nil }
        shape = nil
    }

    mutating func choose(_ mood: MoodType) {
        self.mood = mood
        shape = nil
    }

    mutating func choose(_ length: EveningLength) {
        self.length = length
        shape = nil
    }

    mutating func replaceStop(at index: Int, with role: StopRole, in outline: [StopRole]) {
        guard outline.indices.contains(index), !outline.contains(role) else { return }
        var roles = outline
        stopTimes?[roles[index]] = nil
        roles[index] = role
        shape = roles
    }

    mutating func removeStop(at index: Int, in outline: [StopRole]) {
        guard outline.count > 1, outline.indices.contains(index) else { return }
        var roles = outline
        stopTimes?[roles[index]] = nil
        roles.remove(at: index)
        shape = roles
    }

    mutating func addStop(_ role: StopRole, to outline: [StopRole]) {
        guard outline.count < Self.maxStops, !outline.contains(role) else { return }
        shape = outline + [role]
    }

    mutating func toggle(_ kind: EveningKind) {
        nightIn = false
        shape = nil
        if kinds.contains(kind) {
            kinds.remove(kind)
        } else {
            kinds.insert(kind)
        }
    }

    mutating func toggle(_ vibe: Vibe) {
        shape = nil
        if vibes.contains(vibe) {
            vibes.remove(vibe)
        } else {
            vibes.insert(vibe)
        }
    }

    mutating func chooseLastStop() {
        nightIn = false
        kinds = [.drinks]
        shape = nil
    }

    mutating func chooseNightIn() {
        nightIn = true
        kinds = []
    }

    mutating func planTonight() {
        setTime(start: nil, end: nil)
    }

    mutating func planTomorrow() {
        setTime(start: EveningDay.tomorrowEvening(), end: nil)
    }

    mutating func setTime(start: Date?, end: Date?) {
        startTime = start
        endTime = end
        stopTimes = nil
        hasChosenDay = true
    }

    mutating func setTime(_ time: Date, forStop role: StopRole) {
        var times = stopTimes ?? [:]
        times[role] = time
        stopTimes = times
    }

    mutating func moveToTomorrowEvening() {
        planTomorrow()
        nightIn = false
        kinds = []
        shape = nil
    }

    mutating func choose(_ level: SpendLevel) {
        if (spend == .free) != (level == .free) { shape = nil }
        spend = level
        exact = nil
    }

    mutating func choose(_ amount: ExactAmount) {
        exact = amount
        spend = nil
    }

    mutating func apply(_ fix: PlanFix) {
        switch fix.action {
        case .raiseBudget(let amount):
            if var exact {
                exact.amount = amount ?? Int((Double(exact.amount) * 1.5).rounded())
                self.exact = exact
            } else {
                let next = SpendLevel.allCases.first { $0.weight == (spend?.weight ?? 0) + 1 }
                spend = next ?? .treat
            }
        case .widenRange(let wider):
            range = wider
        case .fewerStops:
            length = eveningLength == .full ? .two : .one
            shape = nil
        case .nightIn:
            nightIn = true
        }
    }

    static func appending(_ idea: String, to text: String, separator: String, lowercased: Bool) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return idea }
        return "\(trimmed)\(separator)\(lowercased ? idea.lowercased() : idea)"
    }
}
