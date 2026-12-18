//
//  ExactAmountViewModel.swift
//  Planout
//

import Foundation

@Observable
@MainActor
final class ExactAmountViewModel {
    var amount = ""
    var perPerson = false
    var currency = BudgetText.fallbackCurrency
    private var people = 2

    var value: Int? {
        Int(amount.filter(\.isNumber)).flatMap { $0 > 0 ? $0 : nil }
    }

    var symbol: String { BudgetText.symbol(for: currency) }

    var currencies: [String] {
        BudgetText.currencies.contains(currency) ? BudgetText.currencies : [currency] + BudgetText.currencies
    }

    func label(for code: String) -> String {
        "\(code) · \(BudgetText.name(for: code))"
    }

    var splitLine: String? {
        guard let value, people > 1 else { return nil }
        let code = currency
        let format = { (number: Int) in number.formatted(.currency(code: code).precision(.fractionLength(0))) }
        return perPerson
            ? String(localized: "About \(format(value * people)) in total for \(people) of you")
            : String(localized: "About \(format(value / people)) each for \(people) of you")
    }

    func load(from draft: PlanDraft, area: PlanLocation?) {
        people = draft.people
        currency = BudgetText.currency(in: area)
        perPerson = people > 1 ? draft.exact?.perPerson ?? false : false
        if let exact = draft.exact {
            amount = "\(exact.amount)"
            currency = exact.currencyCode
        }
    }

    func result() -> ExactAmount? {
        guard let value else { return nil }
        return ExactAmount(amount: value, perPerson: perPerson, currency: currency)
    }

    var showsSplit: Bool { people > 1 }
}
