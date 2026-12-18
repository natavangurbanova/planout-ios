//
//  BudgetText.swift
//  Planout
//

import Foundation

nonisolated enum BudgetText {
    static let currencies = [
        "USD", "EUR", "GBP", "AZN", "TRY", "AED", "GEL", "KZT", "UAH", "CHF",
        "CAD", "AUD", "JPY", "CNY", "INR", "SAR", "QAR", "SGD", "SEK", "NOK", "PLN", "CZK"
    ]

    static var fallbackCurrency: String { Locale.current.currency?.identifier ?? "USD" }

    static func currency(in area: PlanLocation?) -> String {
        CurrencyPreference.chosen ?? area?.currency ?? fallbackCurrency
    }

    static var symbol: String { symbol(for: fallbackCurrency) }

    static func symbol(for code: String) -> String {
        var locale = Locale.current.identifier
        if code == "USD" { locale = "en_US" }
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = Locale(identifier: locale)
        formatter.currencyCode = code
        return formatter.currencySymbol ?? code
    }

    static func name(for code: String) -> String {
        Locale.current.localizedString(forCurrencyCode: code) ?? code
    }

    static func exact(_ exact: ExactAmount) -> String {
        let sign = symbol(for: exact.currencyCode)
        return exact.perPerson
            ? String(localized: "\(sign)\(exact.amount) per person")
            : String(localized: "\(sign)\(exact.amount) total")
    }
}
