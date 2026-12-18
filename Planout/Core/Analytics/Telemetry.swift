//
//  Telemetry.swift
//  Planout
//

import FirebaseAnalytics
import FirebaseCore
import FirebaseCrashlytics
import Foundation

nonisolated enum Telemetry {

    static func start() {
        guard FirebaseApp.app() == nil,
              Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil
        else { return }
        FirebaseApp.configure()
        #if DEBUG
        Analytics.setAnalyticsCollectionEnabled(false)
        Crashlytics.crashlytics().setCrashlyticsCollectionEnabled(false)
        #endif
    }

    enum Event: String {
        case planStarted = "plan_started"
        case planStopped = "plan_stopped"
        case planMade = "plan_made"
        case planFailed = "plan_failed"
        case planKept = "plan_kept"
        case paywallShown = "paywall_shown"
    }

    static func log(_ event: Event, _ parameters: [String: Any]? = nil) {
        guard FirebaseApp.app() != nil else { return }
        Analytics.logEvent(event.rawValue, parameters: parameters)
    }
}
