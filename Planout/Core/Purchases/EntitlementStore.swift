//
//  EntitlementStore.swift
//  Planout
//

import Foundation
import OSLog
import RevenueCat

@Observable
@MainActor
final class EntitlementStore {

    struct Subscription: Equatable {
        let expirationDate: Date?
        let willRenew: Bool
        let isTrial: Bool
    }

    enum Status: Equatable {
        case unknown
        case free
        case pro(Subscription)
    }

    enum StoreError: LocalizedError {
        case notConfigured
        case timedOut

        var errorDescription: String? {
            switch self {
            case .notConfigured:
                "Purchases aren't available yet. Try again later."
            case .timedOut:
                "Couldn't reach the store just now. Check your connection and try again."
            }
        }
    }

    private(set) var status: Status = .unknown
    private(set) var managementURL: URL?

    private var hasIdentified = false
    private var identifiedUserID: String?
    private var updatesTask: Task<Void, Never>?
    private let logger = Logger(subsystem: "com.natavangurbanova.Planout", category: "purchases")

    var isPro: Bool {
        if case .pro = status { return true }
        return false
    }

    var appUserID: String? {
        guard PurchasesConfig.isConfigured, Purchases.isConfigured, identifiedUserID != nil else { return nil }
        return Purchases.shared.appUserID
    }

    static func configureSDK() {
        guard PurchasesConfig.isConfigured, !Purchases.isConfigured else { return }
        #if DEBUG
        Purchases.logLevel = .debug
        #endif
        Purchases.configure(withAPIKey: PurchasesConfig.apiKey)
    }

    func identify(_ userID: String?) async {
        guard PurchasesConfig.isConfigured else {
            status = .free
            return
        }
        guard !hasIdentified || userID != identifiedUserID else { return }
        hasIdentified = true
        identifiedUserID = userID

        do {
            if let userID {
                let (info, _) = try await withTimeout { try await Purchases.shared.logIn(userID) }
                apply(info)
            } else if !Purchases.shared.isAnonymous {
                apply(try await withTimeout { try await Purchases.shared.logOut() })
            } else {
                apply(try await withTimeout { try await Purchases.shared.customerInfo() })
            }
        } catch {
            logger.error("identify failed: \(error.localizedDescription, privacy: .public)")
            if status == .unknown { status = .free }
        }

        observeUpdates()
    }

    func apply(_ info: CustomerInfo) {
        managementURL = info.managementURL

        guard let entitlement = info.entitlements[PurchasesConfig.entitlementID],
              entitlement.isActive
        else {
            status = .free
            return
        }

        status = .pro(Subscription(
            expirationDate: entitlement.expirationDate,
            willRenew: entitlement.willRenew,
            isTrial: entitlement.periodType == .trial
        ))
    }

    private func observeUpdates() {
        guard updatesTask == nil else { return }
        updatesTask = Task { [weak self] in
            for await info in Purchases.shared.customerInfoStream {
                self?.apply(info)
            }
        }
    }
}

private func withTimeout<T: Sendable>(
    _ duration: Duration = .seconds(12),
    _ work: @escaping @Sendable () async throws -> T
) async throws -> T {
    try await withThrowingTaskGroup(of: T.self) { group in
        group.addTask { try await work() }
        group.addTask {
            try await Task.sleep(for: duration)
            throw EntitlementStore.StoreError.timedOut
        }
        let result = try await group.next()!
        group.cancelAll()
        return result
    }
}

#if DEBUG
extension EntitlementStore {
    func logConfiguration() async {
        let log = Logger(subsystem: "com.natavangurbanova.Planout", category: "purchases")

        guard PurchasesConfig.isConfigured else {
            log.notice("no API key set")
            return
        }

        do {
            let offerings = try await Purchases.shared.offerings()
            if let current = offerings.current {
                let packages = current.availablePackages.map(\.identifier).joined(separator: ", ")
                log.notice("current offering '\(current.identifier, privacy: .public)' packages: [\(packages, privacy: .public)]")
            } else {
                log.error("no current offering — mark one as Current in RevenueCat → Offerings")
            }

            let info = try await Purchases.shared.customerInfo()
            let all = info.entitlements.all.keys.joined(separator: ", ")
            log.notice("entitlements on file: [\(all, privacy: .public)] — app looks for '\(PurchasesConfig.entitlementID, privacy: .public)'")
        } catch {
            log.error("offerings failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
#endif
