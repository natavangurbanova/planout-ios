//
//  ExactAmountSheet.swift
//  Planout
//

import SwiftUI

struct ExactAmountSheet: View {
    @Environment(AppRouter.self) private var router
    @Environment(LocationStore.self) private var locations
    @Environment(\.dismiss) private var dismiss
    @State private var model = ExactAmountViewModel()
    @FocusState private var focused: Bool
    let onDone: (ExactAmount) -> Void

    var body: some View {
        @Bindable var model = model
        VStack(alignment: .leading, spacing: 18) {
            SheetHeader(kicker: "Budget", title: Text("How much, roughly?")) { dismiss() }

            VStack(spacing: 14) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(verbatim: model.symbol)
                        .font(Typo.serif(30))
                        .foregroundStyle(Theme.Palette.accentBright)
                    TextField("0", text: $model.amount)
                        .keyboardType(.numberPad)
                        .focused($focused)
                        .font(Typo.serif(44))
                        .monospacedDigit()
                        .fixedSize()
                        .accessibilityLabel("Amount")
                }
                .frame(maxWidth: .infinity)
                .frame(height: 64)

                Menu {
                    Picker("Currency", selection: $model.currency) {
                        ForEach(model.currencies, id: \.self) { code in
                            Text(verbatim: model.label(for: code)).tag(code)
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(verbatim: model.label(for: model.currency))
                            .font(Typo.sans(13.5, .semibold))
                            .lineLimit(1)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.5))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .frame(height: 34)
                    .glassSurface(in: .capsule)
                }
                .accessibilityLabel("Currency")
            }
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
            .background(Color.white.opacity(0.045), in: .rect(cornerRadius: Theme.R.xl))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.R.xl)
                    .stroke(focused ? Theme.Palette.accent.opacity(0.55) : Color.white.opacity(0.10), lineWidth: focused ? 1.5 : 1)
            }
            .contentShape(.rect)
            .onTapGesture { focused = true }

            if model.showsSplit {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 2) {
                        segment("Total", isOn: !model.perPerson) { model.perPerson = false }
                        segment("Per person", isOn: model.perPerson) { model.perPerson = true }
                    }
                    .padding(4)
                    .glassSurface(in: .capsule)

                    Text(verbatim: model.splitLine ?? " ")
                        .font(Typo.caption)
                        .foregroundStyle(Color.white.opacity(0.5))
                        .contentTransition(.numericText())
                        .padding(.leading, 6)
                }
            }

            PrimaryButton(title: "Use this budget", height: 54) {
                guard let amount = model.result() else { return }
                onDone(amount)
            }
            .disabled(model.value == nil)
            .opacity(model.value == nil ? 0.38 : 1)
        }
        .padding(.horizontal, 22)
        .padding(.top, 22)
        .padding(.bottom, 12)
        .presentationDetents([.height(model.showsSplit ? 470 : 400)])
        .planSheet()
        .dismissesKeyboard { focused = false }
        .onAppear { model.load(from: router.draft, area: locations.selected) }
        .task {
            try? await Task.sleep(for: .milliseconds(550))
            withAnimation(.smooth(duration: 0.35)) { focused = true }
        }
    }

    private func segment(_ title: LocalizedStringResource, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(Typo.sans(13.5, isOn ? .semibold : .regular))
                .foregroundStyle(isOn ? .white : Color.white.opacity(0.7))
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(isOn ? Color.white.opacity(0.12) : .clear, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(LiftButtonStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
