//
//  FeedbackService.swift
//  Planout
//

import Foundation

nonisolated enum FeedbackConfig {
    static let accessKey = ""
    static let endpoint = "https://api.web3forms.com/submit"

    static var isConfigured: Bool { !accessKey.isEmpty }
}

nonisolated struct FeedbackSubmission: Sendable {
    let kind: FeedbackKind
    let message: String
    let senderName: String?
    let replyEmail: String?
}

nonisolated enum FeedbackError: LocalizedError {
    case offline
    case rateLimited
    case rejected

    var errorDescription: String? {
        switch self {
        case .offline:
            String(localized: "You're offline. Your message is saved — send it when you're back online.")
        case .rateLimited:
            String(localized: "Too many messages at once. Give it a minute and try again.")
        case .rejected:
            String(localized: "That didn't go through. Your message is saved — please try again.")
        }
    }
}

nonisolated enum FeedbackService {

    static func send(_ submission: FeedbackSubmission) async throws {
        guard let url = URL(string: FeedbackConfig.endpoint) else { throw FeedbackError.rejected }

        var payload: [String: String] = [
            "access_key": FeedbackConfig.accessKey,
            "subject": "[Planout] \(submission.kind.subjectTag)",
            "from_name": submission.senderName.map { "Planout — \($0)" } ?? "Planout",
            "Type": submission.kind.subjectTag,
            "Message": submission.message,
            "App": Diagnostics.summary,
        ]
        if let email = submission.replyEmail {
            payload["email"] = email
        }

        var request = URLRequest(url: url, timeoutInterval: 20)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = try JSONEncoder().encode(payload)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let error as URLError where Self.offlineCodes.contains(error.code) {
            throw FeedbackError.offline
        } catch {
            throw FeedbackError.rejected
        }

        guard let http = response as? HTTPURLResponse else { throw FeedbackError.rejected }
        if http.statusCode == 429 { throw FeedbackError.rateLimited }

        struct Reply: Decodable { let success: Bool }
        guard (200..<300).contains(http.statusCode),
              (try? JSONDecoder().decode(Reply.self, from: data))?.success == true
        else { throw FeedbackError.rejected }
    }

    private static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .networkConnectionLost, .timedOut,
        .cannotFindHost, .cannotConnectToHost, .dataNotAllowed,
    ]
}

nonisolated enum Diagnostics {
    static var summary: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        let os = ProcessInfo.processInfo.operatingSystemVersion
        return "Planout \(version) (\(build)) · iOS \(os.majorVersion).\(os.minorVersion).\(os.patchVersion) · \(deviceModel)"
    }

    private static var deviceModel: String {
        var system = utsname()
        uname(&system)
        return withUnsafeBytes(of: &system.machine) { buffer in
            String(decoding: buffer.prefix { $0 != 0 }, as: UTF8.self)
        }
    }
}
