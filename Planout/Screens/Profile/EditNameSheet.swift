//
//  EditNameSheet.swift
//  Planout
//

import SwiftUI

struct EditNameSheet: View {
    let initialName: String
    let onSave: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @FocusState private var isFocused: Bool

    private static let maxLength = 40

    init(initialName: String, onSave: @escaping (String) -> Void) {
        self.initialName = initialName
        self.onSave = onSave
        _name = State(initialValue: initialName)
    }

    private var trimmed: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        !trimmed.isEmpty && trimmed != initialName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Your name")
                    .font(Typo.title3)
                Spacer()
                Button { dismiss() } label: {
                    IconView(icon: Icons.close, size: 13, color: Theme.Ink.dim, lineWidth: 1.8)
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(GlassButtonStyle(in: .circle))
                .accessibilityLabel("Close")
            }

            TextField("First and last name", text: $name)
                .font(Typo.sans(17))
                .textContentType(.name)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($isFocused)
                .onSubmit(save)
                .padding(.horizontal, 16)
                .frame(height: 54)
                .glassSurface(in: .rect(cornerRadius: Theme.R.lg))
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.R.lg)
                        .stroke(isFocused ? Theme.Palette.accent : Theme.Surface.optionStroke, lineWidth: 1)
                }
                .onChange(of: name) { _, newValue in
                    if newValue.count > Self.maxLength {
                        name = String(newValue.prefix(Self.maxLength))
                    }
                }

            Text("Shown on Home and in your profile.")
                .font(Typo.caption)
                .foregroundStyle(Theme.Ink.tertiary)

            PrimaryButton(title: "Save", height: 52) { save() }
                .disabled(!canSave)
                .opacity(canSave ? 1 : 0.45)
                .padding(.top, 4)
        }
        .foregroundStyle(.white)
        .padding(24)
        .presentationDetents([.height(330)])
        .dismissesKeyboard { isFocused = false }
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.R.panel)
        .presentationBackground(Theme.Palette.inkSoft)
        .onAppear { isFocused = true }
    }

    private func save() {
        guard canSave else { return }
        onSave(trimmed)
        dismiss()
    }
}
