//
//  PlanoutApp.swift
//  Planout
//
//  Created by Natavan Gurbanova on 11.08.26.
//

import SwiftData
import SwiftUI

@main
struct PlanoutApp: App {
    @State private var router = AppRouter()
    @State private var session = SessionStore()
    @State private var library = PlanLibrary()
    @State private var entitlements = EntitlementStore()
    @State private var locations = LocationStore()
    @State private var locationManager = LocationManager()
    @State private var plans = PlanStore()
    @State private var descriptions = PlaceDescriptionStore()
    @State private var weather = WeatherStore()
    @State private var placeLinks = PlaceLinkStore()

    init() {
        Telemetry.start()
    }

    private let container: ModelContainer = {
        let schema = Schema([UserProfile.self, SavedPlan.self])
        do {
            return try ModelContainer(for: schema)
        } catch {
            let fallback = ModelConfiguration(isStoredInMemoryOnly: true)
            return try! ModelContainer(for: schema, configurations: fallback)
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(router)
                .environment(session)
                .environment(library)
                .environment(entitlements)
                .environment(locations)
                .environment(locationManager)
                .environment(plans)
                .environment(descriptions)
                .environment(weather)
                .environment(placeLinks)
                .modelContainer(container)
                .task {
                    EntitlementStore.configureSDK()
                    router.library = library
                    router.entitlements = entitlements
                    library.attach(container.mainContext)
                    session.attach(container.mainContext)
                    await session.restore()
                }
        }
    }
}
