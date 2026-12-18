//
//  LocationPickerSheet.swift
//  Planout
//

import CoreLocation
import SwiftUI

struct LocationPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(LocationStore.self) private var locations
    @Environment(LocationManager.self) private var locationManager
    @Environment(\.openURL) private var openURL

    @State private var model = LocationPickerViewModel(scope: .areas)
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            searchField
            useMyLocation
            pickOnMap

            if !model.results.isEmpty {
                resultList
            } else if model.isSearching {
                ProgressView().tint(.white).frame(maxWidth: .infinity).padding(.top, 20)
            } else if model.showsNoResults {
                Text("No places found for that search.")
                    .font(Typo.caption)
                    .foregroundStyle(Theme.Ink.tertiary)
                    .padding(.top, 8)
            }

            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(24)
        .contentShape(.rect)
        .onTapGesture { isFocused = false }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.R.panel)
        .presentationBackground(Theme.Palette.inkSoft)
        .onAppear { model.searchNear(locations.selected) }
        .task(id: model.query) { await model.runSearch() }
        .sheet(isPresented: $model.isPickingOnMap) {
            AreaMapPicker(start: locations.selected) { area in
                locations.select(area)
                dismiss()
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                KickerText(text: "Plan around")
                Text("Which area?")
                    .font(Typo.title3)
            }
            Spacer()
            Button { dismiss() } label: {
                IconView(icon: Icons.close, size: 13, color: Theme.Ink.dim, lineWidth: 1.8)
                    .frame(width: 32, height: 32)
            }
            .buttonStyle(GlassButtonStyle(in: .circle))
            .accessibilityLabel("Close")
        }
    }

    private var searchField: some View {
        TextField("City, district or place", text: $model.query)
            .font(Typo.sans(16))
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()
            .focused($isFocused)
            .padding(.horizontal, 16)
            .frame(height: 52)
            .glassSurface(in: .rect(cornerRadius: Theme.R.lg))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.R.lg)
                    .stroke(isFocused ? Theme.Palette.accent.opacity(0.6) : .clear, lineWidth: 1.5)
            }
    }

    @ViewBuilder
    private var useMyLocation: some View {
        if locationManager.access == .denied || locationManager.access == .restricted {
            VStack(alignment: .leading, spacing: 10) {
                Text("Location is off for Planout. Turn it on in Settings, or search for a city.")
                    .font(Typo.caption)
                    .foregroundStyle(Theme.Ink.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Open Settings") {
                    if let url = URL(string: "app-settings:") { openURL(url) }
                }
                .font(Typo.sans(14, .medium))
                .foregroundStyle(Theme.Palette.accent)
            }
        } else {
            Button { Task { await useDeviceLocation() } } label: {
                HStack(spacing: 12) {
                    IconView(icon: Icons.pin, size: 16, color: Theme.Palette.accent, lineWidth: 1.6)
                    Text("Current location")
                        .font(Typo.sans(15, .medium))
                    Spacer()
                    if model.isLocating { ProgressView().controlSize(.small).tint(Theme.Ink.tertiary) }
                }
                .padding(.horizontal, 16)
                .frame(height: 52)
                .contentShape(.rect)
            }
            .buttonStyle(GlassButtonStyle(in: .rect(cornerRadius: Theme.R.lg)))
            .disabled(model.isLocating)
        }
    }

    private var pickOnMap: some View {
        Button { model.isPickingOnMap = true } label: {
            HStack(spacing: 12) {
                IconView(icon: Icons.compass, size: 16, color: Theme.Palette.accent, lineWidth: 1.6)
                Text("Choose on the map")
                    .font(Typo.sans(15, .medium))
                Spacer()
                IconView(icon: Icons.chevronRight, size: 12, color: Color.white.opacity(0.3), lineWidth: 1.7)
            }
            .padding(.horizontal, 16)
            .frame(height: 52)
            .contentShape(.rect)
        }
        .buttonStyle(GlassButtonStyle(in: .rect(cornerRadius: Theme.R.lg)))
    }

    private var resultList: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(Array(model.results.enumerated()), id: \.offset) { index, place in
                    if index > 0 { ProfileRowDivider() }
                    Button {
                        locations.select(place)
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            Text(verbatim: place.name)
                                .font(Typo.sans(15))
                                .frame(maxWidth: .infinity, alignment: .leading)
                            IconView(icon: Icons.chevronRight, size: 12, color: Color.white.opacity(0.3), lineWidth: 1.7)
                        }
                        .padding(.horizontal, 17)
                        .padding(.vertical, 15)
                        .contentShape(.rect)
                    }
                    .buttonStyle(RowButtonStyle())
                }
            }
            .glassSurface(in: .rect(cornerRadius: Theme.R.card))
        }
        .scrollDismissesKeyboard(.immediately)
        .scrollIndicators(.hidden)
    }

    private func useDeviceLocation() async {
        guard let place = await model.deviceLocation(using: locationManager) else { return }
        locations.select(place)
        dismiss()
    }
}
