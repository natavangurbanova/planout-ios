//
//  ProfileComponents.swift
//  Planout
//

import RevenueCat
import RevenueCatUI
import SwiftUI

struct ProfileListCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .clipShape(.rect(cornerRadius: Theme.R.card))
        .glassSurface(in: .rect(cornerRadius: Theme.R.card))
    }
}

struct ProfileRowDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color.white.opacity(0.055))
            .frame(height: 1)
    }
}

struct ProfileSection<Content: View>: View {
    let title: LocalizedStringResource
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            KickerText(text: title, color: Theme.Ink.quaternary)
            content
        }
    }
}

struct ProfileRowLabel: View {
    let title: LocalizedStringResource
    var value: Text? = nil
    var showsChevron = true
    var isLoading = false

    var body: some View {
        HStack(spacing: 12) {
            Text(title)
                .font(Typo.sans(15))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity, alignment: .leading)

            if isLoading {
                ProgressView().controlSize(.small).tint(Theme.Ink.tertiary)
            } else if let value {
                value
                    .font(Typo.sans(13.5))
                    .foregroundStyle(Color.white.opacity(0.42))
                    .lineLimit(1)
            }

            if showsChevron {
                IconView(icon: Icons.chevronRight, size: 13, color: Color.white.opacity(0.3), lineWidth: 1.7)
            }
        }
        .padding(.horizontal, 17)
        .padding(.vertical, 15)
        .contentShape(.rect)
    }
}

struct CompactButton: View {
    let title: LocalizedStringResource
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Typo.sans(14, .semibold))
                .foregroundStyle(Theme.Palette.ink)
                .lineLimit(1)
                .padding(.horizontal, 16)
                .frame(height: 40)
                .background(.white, in: .rect(cornerRadius: Theme.R.sm))
        }
        .buttonStyle(LiftButtonStyle())
    }
}

extension View {
    @ViewBuilder
    func customerCenter(
        isPresented: Binding<Bool>,
        isPro: Bool,
        restoreCompleted: @escaping (CustomerInfo) -> Void
    ) -> some View {
        if isPro {
            presentCustomerCenter(isPresented: isPresented, restoreCompleted: restoreCompleted)
        } else {
            self
        }
    }
}

struct StatTile: View {
    let value: Text
    let label: LocalizedStringResource

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            value
                .font(Typo.serif(24))
                .tracking(-0.3)
                .lineLimit(1)
                .minimumScaleFactor(0.55)

            Text(label)
                .font(Typo.sans(10))
                .tracking(1.4)
                .textCase(.uppercase)
                .foregroundStyle(Color.white.opacity(0.4))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.horizontal, 13)
        .padding(.vertical, 15)
        .glassSurface(in: .rect(cornerRadius: Theme.R.button))
        .accessibilityElement(children: .combine)
    }
}

struct HistoryRow: View {
    let plan: SavedPlan

    var body: some View {
        HStack(spacing: 13) {
            IconView(icon: plan.activity.icon, size: 19, color: Theme.Palette.accent, lineWidth: 1.4)

            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: plan.title)
                    .font(Typo.sans(15, .semibold))
                    .tracking(Typo.Track.body)
                    .lineLimit(1)
                Text("\(Self.day(plan.acceptedAt ?? plan.createdAt)) · \(String(localized: plan.company.companionLabel))")
                    .font(Typo.caption)
                    .foregroundStyle(Color.white.opacity(0.42))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            IconView(icon: Icons.check, size: 14, color: Theme.Palette.sage, lineWidth: 1.8)
        }
        .padding(.horizontal, 17)
        .padding(.vertical, 15)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private static func day(_ date: Date, calendar: Calendar = .current) -> String {
        let evening = EveningDay.start(of: date, calendar: calendar)
        let tonight = EveningDay.start(of: .now, calendar: calendar)
        let daysAgo = calendar.dateComponents([.day], from: evening, to: tonight).day ?? 0

        if daysAgo <= 0 { return String(localized: "Tonight") }
        if daysAgo == 1 { return String(localized: "Last night") }
        if daysAgo < 7 { return evening.formatted(.dateTime.weekday(.abbreviated)) }
        return evening.formatted(.dateTime.day().month(.abbreviated))
    }
}
