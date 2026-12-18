//
//  ResultComponents.swift
//  Planout
//

import MapKit
import SwiftUI

struct RouteMap: View {
    let plan: EveningPlan
    let routes: [MKPolyline]

    var body: some View {
        Map(initialPosition: .region(plan.mapRegion), interactionModes: .zoom) {
            if routes.isEmpty {
                MapPolyline(coordinates: plan.venues.map(\.coordinate))
                    .stroke(Theme.Palette.accentBright.opacity(0.8), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [1, 7]))
            } else {
                ForEach(Array(routes.enumerated()), id: \.offset) { _, route in
                    MapPolyline(route)
                        .stroke(Theme.Palette.accentBright, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                }
            }
            ForEach(Array(plan.venues.enumerated()), id: \.element.id) { index, venue in
                Annotation(venue.name, coordinate: venue.coordinate) {
                    StopNumber(number: index + 1, size: 30)
                        .shadow(color: .black.opacity(0.4), radius: 5, y: 2)
                        .offset(x: plan.pinShift(at: index).x, y: plan.pinShift(at: index).y)
                }
            }
            .annotationTitles(.hidden)
        }
        .mapStyle(.standard(elevation: .realistic, emphasis: .muted, pointsOfInterest: .excludingAll))
        .environment(\.colorScheme, .dark)
        .frame(height: 214)
        .clipShape(.rect(cornerRadius: Theme.R.card))
        .overlay { RoundedRectangle(cornerRadius: Theme.R.card).stroke(Color.white.opacity(0.10), lineWidth: 1) }
        .id(plan.venues.map(\.id))
    }
}

extension EveningPlan {
    var mapRegion: MKCoordinateRegion {
        let latitudes = venues.map(\.latitude)
        let longitudes = venues.map(\.longitude)
        guard let south = latitudes.min(), let north = latitudes.max(),
              let west = longitudes.min(), let east = longitudes.max()
        else { return MKCoordinateRegion() }
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (south + north) / 2, longitude: (west + east) / 2),
            span: MKCoordinateSpan(
                latitudeDelta: max((north - south) * 1.8, 0.004), longitudeDelta: max((east - west) * 1.5, 0.004)
            )
        )
    }
}

struct StopNumber: View {
    let number: Int
    var size: CGFloat = 24

    var body: some View {
        Text(verbatim: "\(number)")
            .font(Typo.sans(size * 0.46, .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Theme.Grad.cta, in: .circle)
            .overlay { Circle().stroke(Color.white.opacity(0.85), lineWidth: size > 26 ? 2 : 0) }
    }
}

struct Reassurances: View {
    let lines: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            ForEach(lines, id: \.self) { line in
                HStack(alignment: .top, spacing: 9) {
                    IconView(icon: Icons.check, size: 13, color: Theme.Palette.sage, lineWidth: 2)
                        .padding(.top, 2)
                    Text(verbatim: line)
                        .font(Typo.footnote)
                        .foregroundStyle(Color.white.opacity(0.75))
                        .prettyWrap()
                }
            }
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct InfoPill: View {
    var icon: Icon?
    let text: String

    var body: some View {
        HStack(spacing: 5) {
            if let icon {
                IconView(icon: icon, size: 12, color: Color.white.opacity(0.85), lineWidth: 1.6)
            }
            Text(verbatim: text)
                .font(Typo.caption2)
                .lineLimit(1)
        }
        .foregroundStyle(Color.white.opacity(0.85))
        .padding(.horizontal, 10)
        .frame(height: 26)
        .background(Theme.Palette.ink.opacity(0.32), in: .capsule)
        .overlay { Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1) }
    }
}

struct WalkLink: View {
    let text: String

    var body: some View {
        HStack(spacing: 14) {
            Rectangle()
                .fill(.clear)
                .frame(width: 1.5, height: 22)
                .overlay {
                    Rectangle()
                        .stroke(Theme.Palette.accent.opacity(0.45), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                }
            Text(verbatim: text)
                .font(Typo.caption)
                .foregroundStyle(Color.white.opacity(0.45))
        }
        .padding(.leading, 22)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct BudgetCard: View {
    let plan: EveningPlan

    private static let colors = [Theme.Palette.accent, Theme.Palette.accentBright, Theme.Palette.lilac]

    private var total: Double { plan.totalEstimate ?? 0 }

    var body: some View {
        SoftCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    if let limit = plan.budgetLimit {
                        Text("About \(Text(verbatim: plan.money(total)).fontWeight(.semibold).foregroundStyle(.white)) of \(plan.money(limit))")
                    } else {
                        Text("About \(Text(verbatim: plan.totalText ?? "").fontWeight(.semibold).foregroundStyle(.white)) for the evening")
                    }
                    Spacer()
                    status
                }
                .font(Typo.subhead)
                .foregroundStyle(Color.white.opacity(0.7))
                .monospacedDigit()

                GeometryReader { geo in
                    let scale = max(total, plan.budgetLimit ?? total, 1)
                    HStack(spacing: 1) {
                        ForEach(Array(plan.costs.enumerated()), id: \.offset) { index, cost in
                            Rectangle()
                                .fill(Self.colors[index % Self.colors.count])
                                .frame(width: max(0, geo.size.width * cost.amount / scale - 1))
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.10))
                    .clipShape(.capsule)
                }
                .frame(height: 6)

                FlowLayout(spacing: 14) {
                    ForEach(Array(plan.costs.enumerated()), id: \.offset) { index, cost in
                        HStack(spacing: 4) {
                            if cost.amount > 0 {
                                Circle().fill(Self.colors[index % Self.colors.count]).frame(width: 7, height: 7)
                            }
                            Text(verbatim: cost.amount > 0 ? "\(cost.label) \(plan.money(cost.amount))" : String(localized: "\(cost.label) free"))
                        }
                        .font(Typo.caption)
                        .foregroundStyle(Color.white.opacity(0.45))
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var status: some View {
        if let limit = plan.budgetLimit {
            let difference = limit - total
            if difference >= 0 {
                Text("\(plan.money(difference)) to spare")
                    .font(Typo.sans(12.5, .semibold))
                    .foregroundStyle(Theme.Palette.sage)
            } else {
                Text("\(plan.money(-difference)) over")
                    .font(Typo.sans(12.5, .semibold))
                    .foregroundStyle(Theme.Palette.danger)
            }
        } else if plan.fitsBudget == false {
            Text("A little over budget")
                .font(Typo.sans(12.5, .semibold))
                .foregroundStyle(Theme.Palette.danger)
        }
    }
}

struct PlaceThumb: View {
    let category: VenueCategory?
    var activity: PlanActivity = .nightIn
    var role: StopRole?
    var size: CGFloat = 64

    var body: some View {
        ZStack {
            if let category {
                category.gradient
                RadialGlow(color: category.tint, opacity: 0.55, diameter: size * 1.4, falloff: 0.6)
                    .offset(x: -size * 0.2, y: -size * 0.2)
            } else {
                Theme.Grad.board(Theme.Palette.lilac.opacity(0.5), Theme.Palette.aubergine)
            }
            IconView(icon: role?.icon ?? category?.icon ?? activity.icon, size: size * 0.36, color: .white.opacity(0.92), lineWidth: 1.4)
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: size * 0.25))
    }
}

struct PlaceLinkRow: View {
    let links: PlaceLinks

    @Environment(\.openURL) private var openURL

    var body: some View {
        HStack(spacing: 6) {
            if let website = links.website {
                chip(title: "Website", icon: Icons.globe) { openURL(website) }
            }
            if let social = links.social {
                if links.socialIsInstagram {
                    chip(title: "Instagram", icon: Icons.instagram) { openURL(social) }
                } else {
                    chip(title: "Facebook", icon: Icons.facebook) { openURL(social) }
                }
            }
        }
        .animation(Theme.Motion.standard, value: links)
    }

    private func chip(title: LocalizedStringResource, icon: Icon, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                IconView(icon: icon, size: 12, color: Theme.Palette.accentBright, lineWidth: 1.7)
                Text(title)
                    .font(Typo.sans(12.5, .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(Color.white.opacity(0.06), in: .capsule)
            .overlay { Capsule().stroke(Color.white.opacity(0.10), lineWidth: 1) }
            .contentShape(.capsule)
        }
        .buttonStyle(LiftButtonStyle())
        .transition(.opacity)
    }
}

struct StopAction: View {
    let title: LocalizedStringResource
    let icon: Icon
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                IconView(icon: icon, size: 17, color: Theme.Palette.accentBright, lineWidth: 1.7)
                Text(title)
                    .font(Typo.sans(11.5, .semibold))
                    .foregroundStyle(Color.white.opacity(0.85))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(Color.white.opacity(0.06), in: .rect(cornerRadius: 13))
            .overlay { RoundedRectangle(cornerRadius: 13).stroke(Color.white.opacity(0.08), lineWidth: 1) }
            .contentShape(.rect(cornerRadius: 13))
        }
        .buttonStyle(LiftButtonStyle())
    }
}
