//
//  AppleAuthenticator.swift
//  Planout
//

import AuthenticationServices
import Foundation

nonisolated struct AppleSignInResult: Sendable {
    let userID: String
    let email: String?
    let displayName: String?
    let identityToken: String?
}

enum AppleAuthenticator {

    nonisolated static func configure(_ request: ASAuthorizationAppleIDRequest) {
        request.requestedScopes = [.fullName, .email]
    }

    static func result(from completion: Result<ASAuthorization, Error>) throws -> AppleSignInResult {
        guard AuthConfig.isAppleSignInEnabled else { throw AuthError.appleSignInDisabled }

        let authorization: ASAuthorization
        switch completion {
        case .success(let value): authorization = value
        case .failure(let error): throw mapped(error)
        }

        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            throw AuthError.providerRejected("Apple returned an unexpected credential.")
        }

        return AppleSignInResult(
            userID: credential.user,
            email: credential.email,
            displayName: credential.fullName.flatMap(formatName),
            identityToken: credential.identityToken.flatMap { String(data: $0, encoding: .utf8) }
        )
    }

    static func credentialState(for userID: String) async -> ASAuthorizationAppleIDProvider.CredentialState {
        await withCheckedContinuation { continuation in
            ASAuthorizationAppleIDProvider().getCredentialState(forUserID: userID) { state, _ in
                continuation.resume(returning: state)
            }
        }
    }

    nonisolated private static func formatName(_ components: PersonNameComponents) -> String? {
        let name = components.formatted(.name(style: .medium)).trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? nil : name
    }

    private static func mapped(_ error: Error) -> AuthError {
        guard let error = error as? ASAuthorizationError else {
            AuthLog.failure("Apple sign-in failed", error)
            return .providerRejected(error.localizedDescription)
        }

        let mapped: AuthError = switch error.code {
        case .canceled:
            .canceled
        case .unknown, .notInteractive:
            .providerUnavailable(
                "Apple returned \(error.code). Check that the signing team has the Sign in with Apple capability (a paid Apple Developer Program membership is required — personal teams can't enable it), and that the device is signed in to an Apple Account."
            )
        case .failed, .invalidResponse:
            .providerRejected("Apple couldn't complete the sign-in. Try again.")
        default:
            .providerRejected(error.localizedDescription)
        }

        if !mapped.isCanceled {
            AuthLog.note("Apple sign-in failed — \(mapped.diagnostic)")
        }
        return mapped
    }
}
