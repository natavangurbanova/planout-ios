//
//  MapsLauncher.swift
//  Planout
//

import Foundation
import SwiftUI

enum MapsApp: String, CaseIterable, Identifiable {
    case apple, google

    var id: String { rawValue }

    var label: LocalizedStringResource {
        switch self {
        case .apple: "Apple Maps"
        case .google: "Google Maps"
        }
    }
}

nonisolated enum MapsLauncher {

    static func urls(for venue: Venue, in app: MapsApp) -> (primary: URL, fallback: URL?) {
        let coordinates = "\(venue.latitude),\(venue.longitude)"
        let name = venue.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""

        switch app {
        case .apple:
            let url = URL(string: "https://maps.apple.com/?q=\(name)&ll=\(coordinates)")
            return (url ?? Self.appleFallback, nil)
        case .google:
            let scheme = URL(string: "comgooglemaps://?q=\(name)&center=\(coordinates)")
            let web = URL(string: "https://www.google.com/maps/search/?api=1&query=\(coordinates)")
            guard let scheme, let web else { return (Self.appleFallback, nil) }
            return (scheme, web)
        }
    }

    private static let appleFallback = URL(string: "https://maps.apple.com/")!
}

extension View {
    func directionsChooser(for venue: Binding<Venue?>) -> some View {
        modifier(DirectionsChooser(venue: venue))
    }
}

private struct DirectionsChooser: ViewModifier {
    @Binding var venue: Venue?
    @Environment(\.openURL) private var openURL

    func body(content: Content) -> some View {
        content.confirmationDialog(
            "Open directions in",
            isPresented: Binding(get: { venue != nil }, set: { if !$0 { venue = nil } }),
            titleVisibility: .visible,
            presenting: venue
        ) { target in
            ForEach(MapsApp.allCases) { app in
                Button(String(localized: app.label)) { open(target, in: app) }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func open(_ venue: Venue, in app: MapsApp) {
        let (primary, fallback) = MapsLauncher.urls(for: venue, in: app)
        openURL(primary) { opened in
            if !opened, let fallback { openURL(fallback) }
        }
    }
}
