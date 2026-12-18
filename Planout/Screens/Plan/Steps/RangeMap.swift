//
//  RangeMap.swift
//  Planout
//

import MapKit
import SwiftUI

struct RangeMap: View {
    let location: PlanLocation
    let range: PlanRange
    let onChange: () -> Void

    @State private var camera = MapCameraPosition.automatic

    private var region: MKCoordinateRegion {
        MKCoordinateRegion(
            center: location.coordinate,
            latitudinalMeters: range.searchRadius * 2.3, longitudinalMeters: range.searchRadius * 2.3
        )
    }

    var body: some View {
        Map(position: $camera, interactionModes: []) {
            MapCircle(center: location.coordinate, radius: range.searchRadius)
                .foregroundStyle(Theme.Palette.accent.opacity(0.16))
                .stroke(Theme.Palette.accentBright.opacity(0.8), lineWidth: 1.5)
            Annotation("", coordinate: location.coordinate) {
                Circle()
                    .fill(Theme.Palette.accentBright)
                    .stroke(.white, lineWidth: 2)
                    .frame(width: 13, height: 13)
            }
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
        .environment(\.colorScheme, .dark)
        .allowsHitTesting(false)
        .overlay(alignment: .topLeading) {
            Text(verbatim: range.distanceText)
                .font(Typo.sans(12, .semibold))
                .monospacedDigit()
                .padding(.horizontal, 10)
                .frame(height: 26)
                .glassSurface(in: .capsule, tint: Theme.Palette.ink.opacity(0.5))
                .padding(10)
        }
        .clipShape(.rect(cornerRadius: Theme.R.card))
        .overlay { RoundedRectangle(cornerRadius: Theme.R.card).stroke(Color.white.opacity(0.10), lineWidth: 1) }
        .contentShape(.rect(cornerRadius: Theme.R.card))
        .onTapGesture(perform: onChange)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: location.aroundLine))
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Change the area we search around")
        .onAppear { camera = .region(region) }
        .onChange(of: range) { withAnimation(.smooth(duration: 0.4)) { camera = .region(region) } }
        .onChange(of: location) { withAnimation(.smooth(duration: 0.6)) { camera = .region(region) } }
    }
}

struct AreaBar: View {
    let location: PlanLocation
    let onChange: () -> Void

    var body: some View {
        Button(action: onChange) {
            HStack(spacing: 12) {
                IconView(icon: Icons.pin, size: 16, color: Theme.Palette.accentBright, lineWidth: 1.6)
                    .frame(width: 34, height: 34)
                    .background(Theme.Palette.accent.opacity(0.14), in: .circle)
                VStack(alignment: .leading, spacing: 1) {
                    Text(location.isCurrentLocation ? "Searching around you" : "Searching around")
                        .font(Typo.caption2)
                        .foregroundStyle(Color.white.opacity(0.5))
                    Text(verbatim: location.name)
                        .font(Typo.sans(14.5, .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                Spacer(minLength: 8)
                Text("Change area")
                    .font(Typo.sans(13.5, .semibold))
                    .foregroundStyle(Theme.Palette.accentBright)
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .background(Theme.Palette.accent.opacity(0.16), in: .capsule)
            }
            .padding(.leading, 8)
            .padding(.trailing, 8)
            .frame(height: 52)
            .background(Theme.Surface.optionFill, in: .rect(cornerRadius: Theme.R.lg))
            .overlay { RoundedRectangle(cornerRadius: Theme.R.lg).stroke(Theme.Surface.optionStroke, lineWidth: 1) }
            .contentShape(.rect(cornerRadius: Theme.R.lg))
        }
        .buttonStyle(LiftButtonStyle())
        .accessibilityHint("Choose a city, district or a spot on the map")
    }
}
