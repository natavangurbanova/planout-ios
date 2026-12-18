//
//  PlanSummaryView.swift
//  Planout
//

import SwiftUI

struct PlanSummaryView: View {
    @Environment(AppRouter.self) private var router
    @Environment(LocationStore.self) private var locations
    @Environment(PlanLibrary.self) private var library
    @Environment(EntitlementStore.self) private var entitlements
    @AppStorage(AIConsent.storageKey) private var aiConsent = AIConsent.undecided

    @State private var model = PlanSummaryViewModel()

    private var outOfFreePlans: Bool {
        model.isOutOfFreePlans(library: library, entitlements: entitlements)
    }

    var body: some View {
        @Bindable var model = model
        FlowScreen {
            FlowTopBar(
                step: router.flowSteps.count, total: router.flowSteps.count, allDone: true,
                onClose: { router.stopPlanning() }
            ) {
                router.back()
            }

            StepHeader(
                kicker: "\(router.draft.timeLine)",
                title: router.draft.nightIn ? "Here's your night in" : "Here's your evening",
                subtitle: router.draft.nightIn ? "Tap anything to change it." : "Tap a stop to swap it, or its time to move it."
            )
            .padding(.top, 24)
            .padding(.bottom, 18)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if !router.draft.nightIn {
                        outline
                    }

                    SummaryCard(
                        draft: router.draft,
                        areaLine: model.areaLine(for: router.draft, location: locations.selected),
                        highlightsArea: model.areaChanged,
                        onEdit: { router.edit($0) },
                        onChangeArea: { model.isChoosingLocation = true },
                        onChangeTime: router.draft.nightIn ? nil : { model.isChoosingTime = true }
                    )

                    NoteRow(note: router.draft.note) { router.edit(.note) }

                    if model.areaChanged, let name = locations.selected?.name {
                        InfoNote(text: Text("We'll search around \(name) now. A plan you'd already built stays saved until you keep a new one."))
                            .transition(.opacity)
                    }

                    if aiConsent == .declined, PlannerConfig.isConfigured {
                        Button { model.isAskingConsent = true } label: {
                            Text("Planning without AI\(Text(" · Turn on").foregroundStyle(Theme.Palette.accentBright))")
                                .font(Typo.caption)
                                .foregroundStyle(Color.white.opacity(0.45))
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: 32)
                                .contentShape(.rect)
                        }
                        .buttonStyle(LiftButtonStyle())
                    }
                }
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            .mask {
                VStack(spacing: 0) {
                    Rectangle()
                    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 24)
                }
            }

            FreePlansLine()
                .frame(maxWidth: .infinity)
                .padding(.bottom, 14)

            PrimaryButton(
                title: outOfFreePlans ? "Plan with Planout Pro" : "Plan my evening",
                icon: outOfFreePlans ? Icons.crown : Icons.arrowRight
            ) {
                model.plan(router: router, isOutOfFreePlans: outOfFreePlans)
            }
            LinkText(title: "Start over") { router.startPlan() }
                .padding(.top, 6)
        }
        .overlay(alignment: .top) {
            if model.areaChanged {
                HStack(spacing: 8) {
                    IconView(icon: Icons.check, size: 14, color: Theme.Palette.sage, lineWidth: 1.8)
                    Text("Area updated · answers kept")
                        .font(Typo.sans(13.5))
                }
                .padding(.horizontal, 18)
                .frame(height: 44)
                .glassSurface(in: .capsule, tint: Theme.Palette.dusk.opacity(0.6))
                .padding(.top, 4)
                .transition(.move(edge: .top).combined(with: .opacity))
                .task {
                    await model.waitForAreaNotice()
                    withAnimation(Theme.Motion.standard) { model.areaChanged = false }
                }
            }
        }
        .sheet(isPresented: $model.isChoosingLocation) { LocationPickerSheet() }
        .sheet(isPresented: $model.isChoosingTime) { EveningTimeSheet(draft: router.draft) }
        .sheet(item: $model.editingStop) { stop in
            StopTimeSheet(stop: stop) { time in
                router.update { $0.setTime(time, forStop: stop.slot.role) }
            }
        }
        .aiConsentSheet(isPresented: $model.isAskingConsent) { decision in
            model.decideConsent(decision, router: router)
        }
        .onChange(of: locations.selected) { old, new in
            guard model.locationChanged(from: old, to: new) else { return }
            withAnimation(Theme.Motion.standard) { model.areaChanged = true }
        }
    }

    private var outline: some View {
        let roles = router.outline.slots.map(\.role)
        return OutlineEditor(
            outline: router.outline,
            onReplace: { index, role in router.update { $0.replaceStop(at: index, with: role, in: roles) } },
            onRemove: { index in router.update { $0.removeStop(at: index, in: roles) } },
            onAdd: { role in router.update { $0.addStop(role, to: roles) } },
            onEditTime: { index in model.editTime(at: index, in: router.outline) }
        )
    }
}

private struct NoteRow: View {
    let note: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                IconView(icon: Icons.pencil, size: 15, color: Theme.Palette.accent, lineWidth: 1.6)
                if note.isEmpty {
                    Text("Anything else? An anniversary, an allergy…")
                        .font(Typo.subhead)
                        .foregroundStyle(Color.white.opacity(0.6))
                } else {
                    Text(verbatim: "“\(note)”")
                        .font(Typo.serif(15).italic())
                        .lineLimit(3)
                }
                Spacer(minLength: 0)
                IconView(icon: Icons.chevronRight, size: 11, color: Color.white.opacity(0.35), lineWidth: 1.8)
            }
            .prettyWrap()
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 50)
            .background(Theme.Surface.optionFill, in: .rect(cornerRadius: Theme.R.lg))
            .overlay { RoundedRectangle(cornerRadius: Theme.R.lg).stroke(Theme.Surface.optionStroke, lineWidth: 1) }
            .contentShape(.rect(cornerRadius: Theme.R.lg))
        }
        .buttonStyle(LiftButtonStyle())
    }
}
