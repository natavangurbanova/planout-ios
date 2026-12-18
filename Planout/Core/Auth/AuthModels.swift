//
//  AuthModels.swift
//  Planout
//

import Foundation

nonisolated enum AuthProvider: String, Codable, Sendable, CaseIterable {
    case apple, google

    var displayName: String {
        switch self {
        case .apple: "Apple"
        case .google: "Google"
        }
    }
}

nonisolated struct AuthenticatedUser: Codable, Sendable, Equatable, Identifiable {
    let id: String
    let provider: AuthProvider
    var email: String?
    var displayName: String?

    var initials: String {
        let words = (displayName ?? "")
            .split(separator: " ")
            .prefix(2)
            .compactMap(\.first)

        if !words.isEmpty {
            return String(words).uppercased(with: .current)
        }
        if let first = email?.first {
            return String(first).uppercased(with: .current)
        }
        return "P"
    }

    var givenName: String? {
        displayName?.split(separator: " ").first.map(String.init)
    }
}

nonisolated enum AuthError: LocalizedError, Sendable {
    case canceled
    case appleSignInDisabled
    case googleNotConfigured
    case providerUnavailable(String)
    case invalidCallback
    case stateMismatch
    case providerRejected(String)
    case tokenExchangeFailed(status: Int)
    case malformedIdentityToken

    var errorDescription: String? {
        switch self {
        case .canceled:
            "Sign in was canceled."
        case .appleSignInDisabled:
            "Sign in with Apple is coming soon. Use Google to continue for now."
        case .googleNotConfigured, .providerUnavailable:
            "That sign-in option isn't available yet. Try the other one for now."
        case .invalidCallback, .stateMismatch, .malformedIdentityToken:
            "Something went wrong finishing your sign-in. Try again."
        case .providerRejected(let reason):
            reason
        case .tokenExchangeFailed:
            "Couldn't reach Google just now. Check your connection and try again."
        }
    }

    var diagnostic: String {
        switch self {
        case .appleSignInDisabled:
            "AuthConfig.isAppleSignInEnabled is false — the applesignin entitlement is off so a personal team can still sign device builds."
        case .googleNotConfigured:
            "AuthConfig.googleClientID is still the placeholder. Create an iOS OAuth client in Google Cloud Console and paste its ID."
        case .providerUnavailable(let detail):
            detail
        default:
            String(describing: self)
        }
    }

    var isCanceled: Bool {
        if case .canceled = self { return true }
        return false
    }
}
