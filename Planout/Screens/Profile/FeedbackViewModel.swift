//
//  FeedbackViewModel.swift
//  Planout
//

import Foundation

@Observable
@MainActor
final class FeedbackViewModel {

    enum Phase: Equatable {
        case editing, sending, sent, failed(String)
    }

    var kind: FeedbackKind
    var message: String {
        didSet { messageChanged() }
    }
    var includesAccountEmail = true
    var typedEmail = ""
    private(set) var phase = Phase.editing

    let senderName: String?
    let accountEmail: String?
    private let prefilled: String?

    private static let draftKey = "feedback.draft"
    private static let maxLength = 2000

    init(kind: FeedbackKind, senderName: String?, accountEmail: String?, prefilled: String?) {
        self.kind = kind
        self.senderName = senderName
        self.accountEmail = accountEmail
        self.prefilled = prefilled
        self.message = UserDefaults.standard.string(forKey: Self.draftKey) ?? ""
    }

    var replyableAccountEmail: String? {
        guard let accountEmail, !accountEmail.hasSuffix("privaterelay.appleid.com") else { return nil }
        return accountEmail
    }

    var trimmedTypedEmail: String {
        typedEmail.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var typedEmailIsValid: Bool {
        let parts = trimmedTypedEmail.split(separator: "@")
        return parts.count == 2 && parts[1].contains(".") && !trimmedTypedEmail.contains(" ")
    }

    var showsEmailError: Bool {
        !trimmedTypedEmail.isEmpty && !typedEmailIsValid
    }

    var replyEmail: String? {
        if let replyableAccountEmail { return includesAccountEmail ? replyableAccountEmail : nil }
        return typedEmailIsValid ? trimmedTypedEmail : nil
    }

    var canSend: Bool {
        !trimmedMessage.isEmpty
            && phase != .sending
            && (trimmedTypedEmail.isEmpty || typedEmailIsValid || replyableAccountEmail != nil)
    }

    var isRetry: Bool {
        if case .failed = phase { true } else { false }
    }

    func prepare() {
        if let prefilled, message.isEmpty { message = prefilled + "\n\n" }
    }

    func send() async {
        guard canSend else { return }
        phase = .sending

        let submission = FeedbackSubmission(
            kind: kind,
            message: trimmedMessage,
            senderName: senderName,
            replyEmail: replyEmail
        )

        do {
            try await FeedbackService.send(submission)
            message = ""
            phase = .sent
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    private var trimmedMessage: String {
        message.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func messageChanged() {
        if message.count > Self.maxLength {
            message = String(message.prefix(Self.maxLength))
        }
        UserDefaults.standard.set(message, forKey: Self.draftKey)
        if case .failed = phase { phase = .editing }
    }
}
