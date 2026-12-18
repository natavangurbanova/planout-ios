//
//  CalendarExportModel.swift
//  Planout
//

import SwiftUI

@Observable
@MainActor
final class CalendarExportModel {

    struct Notice: Identifiable {
        let id = UUID()
        let title: LocalizedStringResource
        let message: LocalizedStringResource
        var opensSettings = false
    }

    var notice: Notice?
    private(set) var isAdding = false
    private var revision = 0

    private let exporter = CalendarExporter()

    func isAdded(_ plan: EveningPlan) -> Bool {
        _ = revision
        return exporter.isAdded(plan)
    }

    func add(_ plan: EveningPlan) async {
        guard !isAdding, !isAdded(plan) else { return }
        isAdding = true
        defer { isAdding = false }

        do {
            let count = try await exporter.add(plan)
            revision += 1
            notice = Notice(
                title: "Added to your calendar",
                message: count == 1 ? "Your stop is in your calendar." : "All \(count) stops are in your calendar."
            )
        } catch CalendarExportError.denied {
            notice = Notice(
                title: "Calendar access is off",
                message: "Allow Planout to add events in Settings to save your plan to your calendar.",
                opensSettings: true
            )
        } catch {
            notice = Notice(title: "Couldn't add to calendar", message: "Something went wrong. Please try again.")
        }
    }
}

extension View {
    func calendarExportAlert(_ model: CalendarExportModel) -> some View {
        modifier(CalendarExportAlert(model: model))
    }
}

private struct CalendarExportAlert: ViewModifier {
    let model: CalendarExportModel
    @Environment(\.openURL) private var openURL

    func body(content: Content) -> some View {
        content.alert(
            Text(model.notice?.title ?? ""),
            isPresented: Binding(get: { model.notice != nil }, set: { if !$0 { model.notice = nil } }),
            presenting: model.notice
        ) { notice in
            if notice.opensSettings {
                Button("Open Settings") { if let url = URL(string: "app-settings:") { openURL(url) } }
                Button("Not now", role: .cancel) {}
            } else {
                Button("OK", role: .cancel) {}
            }
        } message: { notice in
            Text(notice.message)
        }
    }
}
