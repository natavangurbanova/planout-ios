//
//  PurchasesConfig.swift
//  Planout
//

import Foundation

nonisolated enum PurchasesConfig {

    #if DEBUG
    static let apiKey = ""
    #else
    static let apiKey = ""
    #endif

    static let entitlementID = "pro"

    static var isConfigured: Bool { !apiKey.isEmpty }
}
