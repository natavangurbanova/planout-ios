//
//  FeedbackSheet.swift
//  Planout
//

import SwiftUI

nonisolated enum FeedbackKind: String, CaseIterable, Identifiable, Sendable {
    case idea, problem, other

    var id: String { rawValue }

    var label: LocalizedStringResource {
        switch self {
        case .idea: "Idea"
        case .problem: "Problem"
        case .other: "Other"
        }
    }

    var prompt: LocalizedStringResource {
        switch self {
        case .idea: "What would make your evenings better?"
        case .problem: "What happened, and what did you expect?"
        case .other: "What's on your mind?"
        }
    }

    var subjectTag: String {
        switch self {
        case .idea: "Idea"
        case .problem: "Problem"
        case .other: "Feedback"
        }
    }
}

struct FeedbackSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var model: FeedbackViewModel
    @FocusState private var focusedField: Field?

    private enum Field { case message, email }

    init(
        kind: FeedbackKind,
        senderName: String?,
        accountEmail: String?,
        prefilled: String? = nil
    ) {
        _model = State(initialValue: FeedbackViewModel(
            kind: kind, senderName: senderName, accountEmail: accountEmail, prefilled: prefilled
        ))
    }

    var body: some View {
        NavigationStack {
            Group {
                if model.phase == .sent {
                    thanks
                } else {
                    form
                }
            }
            .navigationTitle(model.phase == .sent ? "" : "Tell us anything")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(model.phase == .sending)
        .sensoryFeedback(.success, trigger: model.phase == .sent)
        .animation(.smooth, value: model.phase)
    }

    private var form: some View {
        @Bindable var model = model
        return Form {
            Section {
                Picker("Type", selection: $model.kind) {
                    ForEach(FeedbackKind.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }

            Section {
                TextField(String(localized: model.kind.prompt), text: $model.message, axis: .vertical)
                    .lineLimit(6...14)
                    .focused($focusedField, equals: .message)
            } footer: {
                Text("App version and device model are included to help with fixes.")
            }

            replySection

            if case .failed(let reason) = model.phase {
                Section {
                    Label {
                        Text(verbatim: reason)
                    } icon: {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundStyle(.red)
                    }
                    .font(.footnote)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .disabled(model.phase == .sending)
        .onAppear {
            model.prepare()
            focusedField = .message
        }
    }

    @ViewBuilder
    private var replySection: some View {
        @Bindable var model = model
        if let email = model.replyableAccountEmail {
            Section {
                Toggle(isOn: $model.includesAccountEmail) {
                    Text("Include my email for a reply")
                    Text(verbatim: email)
                }
                .tint(Theme.Palette.accent)
            }
        } else {
            Section {
                TextField("Email, if you'd like a reply", text: $model.typedEmail)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focusedField, equals: .email)
            } footer: {
                if model.showsEmailError {
                    Text("That email doesn't look quite right.")
                        .foregroundStyle(.red)
                }
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(role: .close) { dismiss() }
                .disabled(model.phase == .sending)
        }
        if model.phase != .sent {
            ToolbarItem(placement: .confirmationAction) {
                if model.phase == .sending {
                    ProgressView()
                } else {
                    Button(model.isRetry ? "Try again" : "Send", systemImage: "paperplane.fill") {
                        focusedField = nil
                        Task { await model.send() }
                    }
                    .buttonStyle(.glassProminent)
                    .tint(Theme.Palette.accent)
                    .disabled(!model.canSend)
                }
            }
        }
    }

    private var thanks: some View {
        ContentUnavailableView {
            Label("Thank you", systemImage: "checkmark.circle.fill")
                .foregroundStyle(Theme.Palette.sage, .primary)
        } description: {
            if let replyEmail = model.replyEmail {
                Text("It's in our inbox, and we read every message. We'll reply to \(replyEmail).")
            } else {
                Text("It's in our inbox, and we read every message.")
            }
        } actions: {
            Button("Done") { dismiss() }
                .buttonStyle(.glassProminent)
                .tint(Theme.Palette.accent)
                .controlSize(.large)
        }
        .transition(.opacity)
    }
}
