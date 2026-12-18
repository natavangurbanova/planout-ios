//
//  SignInViewModel.swift
//  Planout
//
//  Created by Natavan Gurbanova on 25.08.26.
//

import AuthenticationServices
import Foundation

@Observable
@MainActor
final class SignInViewModel {
    
    private(set) var working: AuthProvider?
    var errorMessage: String?
    
    var isBusy: Bool { working != nil }
    
    var isShowingError: Bool {
        get { errorMessage != nil }
        set { if !newValue { errorMessage = nil } }
    }
    
    func signInWithApple(_ completion: Result<ASAuthorization, Error>, using session: SessionStore) -> Bool {
        do {
            session.signInWithApple(try AppleAuthenticator.result(from: completion))
            return true
        } catch {
            report(error, provider: .apple)
            return false
        }
    }

    func signInWithGoogle(using session: SessionStore, presenting present: WebAuthPresenter) async -> Bool {
        guard working == nil else { return false }

        working = .google
        defer { working = nil }

        do {
            try await session.signInWithGoogle(presenting: present)
            return true
        } catch {
            report(error, provider: .google)
            return false
        }
    }

    private func report(_ error: Error, provider: AuthProvider) {
        if let error = error as? AuthError {
            guard !error.isCanceled else { return }
            AuthLog.note("\(provider.displayName) sign-in failed — \(error.diagnostic)")
            errorMessage = error.errorDescription
        } else {
            AuthLog.failure("\(provider.displayName) sign-in failed", error)
            errorMessage = error.localizedDescription
        }
    }
}
