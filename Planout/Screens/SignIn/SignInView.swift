//
//  SignInView.swift
//  Planout
//
//  Created by Natavan Gurbanova on 25.08.26.
//

import AuthenticationServices
import SwiftUI

struct SignInView: View {
    @Environment(AppRouter.self) private var router
    @Environment(SessionStore.self) private var session
    @Environment(\.webAuthenticationSession) private var webAuthenticationSession
    @State private var model = SignInViewModel()
    
    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            welcome
            Spacer(minLength: 0)
            actions
        }
        .padding(.horizontal, Theme.Metric.flowPadH)
        .padding(.top, Theme.Metric.topPad)
        .padding(.bottom, 34)
        .background(alignment: .top) {
            RadialGlow(color: Theme.Palette.clay, opacity: 0.26, diameter: 420, blur: 0, falloff: 0.7)
                .frame(height: 340)
                .offset(y: -130)
        }
        .alert(
            "Couldn't sign you in",
            isPresented: $model.isShowingError,
            presenting: model.errorMessage
        ) { _ in
            Button("OK", role: .cancel) {}
        } message: { message in
            Text(message)
        }
    }
    
    private var welcome: some View {
        VStack(spacing: 12) {
            AppIconArtwork()
                .frame(width: 72, height: 72)
                .clipShape(.rect(cornerRadius: 72 * 0.2237))
                .overlay {
                    RoundedRectangle(cornerRadius: 72 * 0.2237)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                }
                .markShadow()
                .accessibilityHidden(true)
            
            Text("Welcome to Planout")
                .font(Typo.title1)
                .tracking(Typo.Track.title)
                .padding(.top, 18)
            
            Text("Tonight's plan is ready. Sign in and enjoy it.")
                .font(Typo.callout)
                .foregroundStyle(Theme.Ink.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .frame(maxWidth: 264)
        }
    }
    
    private var actions: some View {
        VStack(spacing: 12) {
            SignInWithAppleButton(.signIn, onRequest: AppleAuthenticator.configure) { completion in
                if model.signInWithApple(completion, using: session) {
                    router.go(.home)
                }
            }
            .signInWithAppleButtonStyle(.white)
            .frame(height: Theme.Metric.authHeight)
            .clipShape(.rect(cornerRadius: Theme.R.xl))
            .disabled(model.isBusy)
            .opacity(model.isBusy ? 0.45 : 1)
            
            HStack(spacing: 14) {
                divider
                Text("or")
                    .font(Typo.sans(12))
                    .foregroundStyle(Color.white.opacity(0.35))
                divider
            }
            .padding(.vertical, 4)
            .accessibilityHidden(true)
            
            OutlineAuthButton(
                title: "Continue with Google",
                icon: Icons.google,
                isLoading: model.working == .google,
                isEnabled: !model.isBusy || model.working == .google
            ) {
                signInWithGoogle()
            }
            
            legal
        }
    }
    
    private var legal: some View {
        Text(Self.legalText)
            .font(Typo.caption)
            .foregroundStyle(Color.white.opacity(0.42))
            .tint(Theme.Palette.accent)
            .multilineTextAlignment(.center)
            .lineSpacing(3)
            .padding(.top, 12)
            .padding(.horizontal, 12)
    }
    
    private static let legalText: AttributedString = {
        let markdown = """
        By continuing you agree to our \
        [Terms](\(Legal.termsURL)) and [Privacy Policy](\(Legal.privacyURL)).
        """
        return (try? AttributedString(markdown: markdown)) ?? AttributedString(markdown)
    }()
    
    private var divider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.1))
            .frame(height: 1)
    }
    
    private func signInWithGoogle() {
        Task {
            let signedIn = await model.signInWithGoogle(using: session) { url, scheme in
                try await webAuthenticationSession.authenticate(
                    using: url,
                    callbackURLScheme: scheme,
                    preferredBrowserSession: .shared
                )
            }
            if signedIn { router.go(.home) }
        }
    }
}

#Preview {
    ZStack {
        Theme.Grad.app.ignoresSafeArea()
        SignInView()
    }
    .environment(AppRouter())
    .environment(SessionStore())
    .preferredColorScheme(.dark)
}
