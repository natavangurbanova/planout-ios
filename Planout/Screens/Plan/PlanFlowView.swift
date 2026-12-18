//
//  PlanFlowView.swift
//  Planout
//

import SwiftUI

struct PlanFlowView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        Group {
            switch router.planStage {
            case .who: WhoStep()
            case .mood: MoodStep()
            case .kind: KindStep()
            case .ownWords: OwnWordsStep()
            case .spend: SpendStep()
            case .range: RangeStep()
            case .note: NoteStep()
            default: WhenStep()
            }
        }
        .id(router.planStage)
        .transition(.opacity)
    }
}

struct MiniButton: View {
    let title: LocalizedStringResource
    var icon: Icon?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon {
                    IconView(icon: icon, size: 13, color: Theme.Palette.accent, lineWidth: 1.6)
                }
                Text(title)
                    .font(Typo.caption)
                    .lineLimit(1)
            }
            .foregroundStyle(Color.white.opacity(0.8))
            .padding(.horizontal, 11)
            .frame(height: 32)
            .background(Color.white.opacity(0.05), in: .rect(cornerRadius: 11))
            .overlay { RoundedRectangle(cornerRadius: 11).stroke(Color.white.opacity(0.10), lineWidth: 1) }
            .contentShape(.rect(cornerRadius: 11))
        }
        .buttonStyle(LiftButtonStyle())
    }
}
