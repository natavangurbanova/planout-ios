//
//  VenueDetailSheet.swift
//  Planout
//

import MapKit
import SwiftUI

struct VenueDetailSheet: View {
    let venue: Venue
    let onPlanAround: (Venue) -> Void

    @Environment(AppRouter.self) private var router
    @Environment(LocationStore.self) private var locations
    @Environment(\.dismiss) private var dismiss
    @State private var model = VenueDetailViewModel()

    var body: some View {
        @Bindable var model = model
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                banner
                details
                actions
                planButton
            }
            .padding(.horizontal, 20)
            .padding(.top, 28)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentSize.height } action: { _, height in
            model.contentHeight = height
        }
        .presentationDetents(
            [.height(model.contentHeight)],
            selection: Binding(get: { .height(model.contentHeight) }, set: { _ in })
        )
        .presentationDragIndicator(.visible)
        .mapItemDetailSheet(item: $model.placeCard)
    }

    private var banner: some View {
        ZStack {
            venue.category.gradient
            RadialGlow(color: venue.category.tint, opacity: 0.55, diameter: 260, falloff: 0.6)
                .offset(x: -60, y: -40)
            IconView(icon: venue.category.icon, size: 30, color: .white.opacity(0.9), lineWidth: 1.4)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 120)
        .clipShape(.rect(cornerRadius: Theme.R.xl))
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 32, height: 32)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .padding(10)
            .accessibilityLabel("Close")
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: venue.name)
                .font(Typo.serif(28))
                .tracking(Typo.Track.title)
                .prettyWrap()

            Text(verbatim: locations.measuresFromYou
                ? String(localized: "\(String(localized: venue.category.label)) · \(venue.distanceText) away")
                : String(localized: venue.category.label))
                .font(Typo.callout)
                .foregroundStyle(.secondary)

            if let address = venue.address {
                Text(verbatim: address)
                    .font(Typo.footnote)
                    .foregroundStyle(.tertiary)
                    .prettyWrap()
            }

            PlaceAbout(
                venue: venue,
                fallback: String(localized: venue.category.suggestion(mood: router.mood ?? .relaxed))
            )
            .padding(.top, 6)
        }
    }

    private var actions: some View {
        HStack(spacing: 8) {
            Button { model.directionsFor = venue } label: {
                action("Directions", "arrow.triangle.turn.up.right.diamond.fill")
            }
            .directionsChooser(for: $model.directionsFor)
            if let call = model.callURL(for: venue) {
                Link(destination: call) { action("Call", "phone.fill") }
            }
            if let website = venue.url {
                Link(destination: website) { action("Website", "safari.fill") }
            }
            if PlaceCard.isAvailable(for: venue) {
                Button { Task { await model.showPlaceCard(for: venue) } } label: {
                    action("Hours", "clock.fill")
                }
            }
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.roundedRectangle(radius: 14))
        .tint(.white)
    }

    private func action(_ title: LocalizedStringResource, _ symbol: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Theme.Palette.accentBright)
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 44)
    }

    private var planButton: some View {
        VStack(spacing: 10) {
            Button { onPlanAround(venue) } label: {
                Label("Plan my evening around this", systemImage: "sparkles")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .frame(height: 30)
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .tint(Theme.Palette.accent)

            Text("Planout will build the rest of the evening around this place.")
                .font(Typo.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }
}
