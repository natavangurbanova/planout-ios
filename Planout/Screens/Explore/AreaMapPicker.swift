//
//  AreaMapPicker.swift
//  Planout
//

import MapKit
import SwiftUI

struct AreaMapPicker: View {
    let start: PlanLocation?
    let onPick: (PlanLocation) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(LocationManager.self) private var locationManager
    @State private var model = AreaMapViewModel()
    @State private var camera = MapCameraPosition.automatic
    @State private var center: CLLocationCoordinate2D?
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        ZStack {
            Map(position: $camera)
                .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
                .environment(\.colorScheme, .dark)
                .onMapCameraChange(frequency: .onEnd) { context in
                    center = context.region.center
                    isSearchFocused = false
                }
                .ignoresSafeArea()

            pin
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                header
                Spacer()
                HStack {
                    Spacer()
                    locateButton
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
                footer
            }
        }
        .ignoresSafeArea(.keyboard)
        .background(Theme.Palette.inkSoft)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.R.panel)
        .onAppear {
            if let start {
                move(to: start)
            } else {
                Task { await locate(fromButton: false) }
            }
        }
        .task(id: model.query) { await model.runSearch(near: center) }
        .task(id: center.map { "\($0.latitude),\($0.longitude)" }) {
            if let center { await model.settle(at: center) }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                searchField
                CircleIconButton(icon: Icons.close, label: "Close", size: 50) { dismiss() }
            }
            if !model.results.isEmpty {
                resultList
            } else if model.showsNoResults {
                Text("No places found for that search.")
                    .font(Typo.caption)
                    .foregroundStyle(Theme.Ink.secondary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .glassSurface(in: .rect(cornerRadius: Theme.R.lg))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 22)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            IconView(icon: Icons.compass, size: 15, color: Theme.Palette.accent, lineWidth: 1.6)
            TextField("Search a city or area", text: $model.query)
                .font(Typo.sans(15.5))
                .foregroundStyle(.white)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($isSearchFocused)
            if model.isSearching {
                ProgressView().controlSize(.small).tint(Theme.Ink.tertiary)
            } else if !model.query.isEmpty {
                Button { model.query = "" } label: {
                    IconView(icon: Icons.close, size: 12, color: Color.white.opacity(0.4), lineWidth: 1.8)
                        .frame(width: 28, height: 28)
                        .contentShape(.circle)
                }
                .buttonStyle(LiftButtonStyle(pressedScale: 0.85))
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 50)
        .glassSurface(in: .rect(cornerRadius: Theme.R.lg), tint: Theme.Palette.ink.opacity(0.5))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.R.lg)
                .stroke(isSearchFocused ? Theme.Palette.accent.opacity(0.6) : .clear, lineWidth: 1.5)
        }
    }

    private var resultList: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(Array(model.results.enumerated()), id: \.offset) { index, place in
                    if index > 0 { ProfileRowDivider() }
                    Button {
                        isSearchFocused = false
                        model.choose(place)
                        move(to: place)
                    } label: {
                        HStack(spacing: 12) {
                            IconView(icon: Icons.pin, size: 14, color: Theme.Palette.accentBright, lineWidth: 1.6)
                            Text(verbatim: place.name)
                                .font(Typo.sans(15))
                                .foregroundStyle(.white)
                                .lineLimit(2)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .contentShape(.rect)
                    }
                    .buttonStyle(RowButtonStyle())
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .frame(maxHeight: 300)
        .fixedSize(horizontal: false, vertical: true)
        .glassSurface(in: .rect(cornerRadius: Theme.R.card), tint: Theme.Palette.ink.opacity(0.6))
        .clipShape(.rect(cornerRadius: Theme.R.card))
    }

    private var pin: some View {
        Circle()
            .fill(Theme.Palette.accent.opacity(0.18))
            .stroke(Theme.Palette.accentBright.opacity(0.8), lineWidth: 1.5)
            .frame(width: 120, height: 120)
            .overlay {
                Circle()
                    .fill(Theme.Palette.accentBright)
                    .stroke(.white, lineWidth: 2)
                    .frame(width: 15, height: 15)
            }
    }

    private var locateButton: some View {
        Button { Task { await locate(fromButton: true) } } label: {
            HStack(spacing: 8) {
                if model.isLocating {
                    ProgressView().controlSize(.small).tint(.white)
                } else {
                    IconView(icon: Icons.locate, size: 15, color: Theme.Palette.accentBright, lineWidth: 1.7)
                }
                Text("My location")
                    .font(Typo.sans(14, .semibold))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 16)
            .frame(height: 44)
            .contentShape(.capsule)
        }
        .buttonStyle(GlassButtonStyle(in: .capsule))
        .disabled(model.isLocating)
        .accessibilityHint("Move the map to where you are")
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                IconView(icon: Icons.pin, size: 15, color: Theme.Palette.accentBright, lineWidth: 1.7)
                Group {
                    if let area = model.area, !model.isNaming {
                        Text(verbatim: area.name)
                    } else {
                        Text("Finding the area…").foregroundStyle(Theme.Ink.tertiary)
                    }
                }
                .font(Typo.sans(15, .medium))
                .lineLimit(2)
                Spacer(minLength: 0)
            }
            PrimaryButton(title: "Plan around here", icon: Icons.arrowRight) {
                guard let area = model.area else { return }
                onPick(area)
            }
            .disabled(model.area == nil || model.isNaming)
            .opacity(model.area == nil || model.isNaming ? 0.5 : 1)
        }
        .foregroundStyle(.white)
        .padding(20)
        .glassSurface(in: .rect(cornerRadius: Theme.R.card))
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }

    private func move(to location: PlanLocation) {
        model.hold(location)
        withAnimation(.smooth(duration: 0.6)) {
            camera = .region(MKCoordinateRegion(center: location.coordinate, latitudinalMeters: 3_000, longitudinalMeters: 3_000))
        }
    }

    private func locate(fromButton: Bool) async {
        switch await model.locate(using: locationManager) {
        case .found(let location):
            move(to: location)
        case .blocked:
            if fromButton, let url = URL(string: "app-settings:") { openURL(url) }
        case .failed:
            break
        }
    }
}
