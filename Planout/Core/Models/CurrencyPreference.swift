//
//  CurrencyPreference.swift
//  Planout
//

import Foundation

nonisolated enum CurrencyPreference {
    static let storageKey = "planout.priceCurrency"

    static var chosen: String? {
        get { UserDefaults.standard.string(forKey: storageKey) }
        set {
            if let newValue {
                UserDefaults.standard.set(newValue, forKey: storageKey)
            } else {
                UserDefaults.standard.removeObject(forKey: storageKey)
            }
        }
    }

    static func choices(including code: String?) -> [String] {
        guard let code, !BudgetText.currencies.contains(code) else { return BudgetText.currencies }
        return [code] + BudgetText.currencies
    }

    static func label(for code: String) -> String {
        "\(code) · \(BudgetText.name(for: code))"
    }
}
