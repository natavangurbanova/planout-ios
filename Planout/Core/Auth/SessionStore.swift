//
//  SessionStore.swift
//  Planout
//

import AuthenticationServices
import Foundation
import SwiftData

@Observable
@MainActor
final class SessionStore {

    private(set) var user: AuthenticatedUser?
    private(set) var isRestoring = true

    var isSignedIn: Bool { user != nil }

    private var context: ModelContext?
    private var revocationTask: Task<Void, Never>?

    private static let installFlag = "planout.hasLaunchedSinceInstall"

    func attach(_ context: ModelContext) {
        self.context = context
    }

    func restore() async {
        defer { isRestoring = false }

        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-PreviewSession") {
            user = AuthenticatedUser(id: "preview-user", provider: .google, email: nil, displayName: "Preview")
            return
        }
        #endif

        guard UserDefaults.standard.bool(forKey: Self.installFlag) else {
            KeychainStore.deleteAll()
            UserDefaults.standard.set(true, forKey: Self.installFlag)
            return
        }

        guard let stored = KeychainStore.read(AuthenticatedUser.self, for: .session) else {
            return
        }

        if stored.provider == .apple {
            let state = await AppleAuthenticator.credentialState(for: stored.id)
            guard state == .authorized else {
                clearSession()
                return
            }
        }

        user = storedProfile(id: stored.id)?.asAuthenticatedUser ?? stored
        observeAppleRevocation()
    }

    func signInWithApple(_ result: AppleSignInResult) {
        if let token = result.identityToken {
            KeychainStore.saveString(token, for: .appleIdentityToken)
        }
        finishSignIn(AuthenticatedUser(
            id: result.userID,
            provider: .apple,
            email: result.email,
            displayName: result.displayName
        ))
    }

    func signInWithGoogle(presenting present: WebAuthPresenter) async throws {
        let result = try await GoogleAuthenticator.signIn(presenting: present)
        if let refreshToken = result.refreshToken {
            KeychainStore.saveString(refreshToken, for: .googleRefreshToken)
        }
        finishSignIn(AuthenticatedUser(
            id: result.userID,
            provider: .google,
            email: result.email,
            displayName: result.displayName
        ))
    }

    private func finishSignIn(_ signedIn: AuthenticatedUser) {
        user = persist(signedIn)
        observeAppleRevocation()
    }

    var profile: UserProfile? {
        user.flatMap { storedProfile(id: $0.id) }
    }

    func updateDisplayName(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        updateProfile { $0.displayName = trimmed.isEmpty ? nil : trimmed }
    }

    func updateProfile(_ change: (UserProfile) -> Void) {
        guard let context, let profile else { return }
        change(profile)
        try? context.save()

        let refreshed = profile.asAuthenticatedUser
        KeychainStore.save(refreshed, for: .session)
        user = refreshed
    }

    func deleteAccount() async {
        guard let user else { return }

        if user.provider == .google,
           let data = KeychainStore.read(.googleRefreshToken),
           let token = String(data: data, encoding: .utf8) {
            await GoogleAuthenticator.revoke(token)
        }

        if let context, let profile = storedProfile(id: user.id) {
            context.delete(profile)
            try? context.save()
        }

        clearSession()
    }

    func signOut() {
        clearSession()
    }

    private func clearSession() {
        revocationTask?.cancel()
        revocationTask = nil
        KeychainStore.deleteAll()
        user = nil
    }

    private func persist(_ user: AuthenticatedUser) -> AuthenticatedUser {
        guard let context else {
            KeychainStore.save(user, for: .session)
            return user
        }

        let profile: UserProfile
        if let existing = storedProfile(id: user.id) {
            existing.merge(user)
            profile = existing
        } else {
            profile = UserProfile(user: user)
            context.insert(profile)
        }

        try? context.save()

        let merged = profile.asAuthenticatedUser
        KeychainStore.save(merged, for: .session)
        return merged
    }

    private func storedProfile(id: String) -> UserProfile? {
        guard let context else { return nil }
        var descriptor = FetchDescriptor<UserProfile>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    private func observeAppleRevocation() {
        guard user?.provider == .apple, revocationTask == nil else { return }

        revocationTask = Task { [weak self] in
            let notifications = NotificationCenter.default.notifications(
                named: ASAuthorizationAppleIDProvider.credentialRevokedNotification
            )
            for await _ in notifications {
                guard !Task.isCancelled else { return }
                self?.signOut()
            }
        }
    }
}

#if DEBUG
extension SessionStore {
    func previewSignIn(_ user: AuthenticatedUser) {
        self.user = user
    }
}
#endif
