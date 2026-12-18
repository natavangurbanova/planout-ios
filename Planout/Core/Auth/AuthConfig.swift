//
//  AuthConfig.swift
//  Planout
//

import Foundation

nonisolated enum AuthConfig {

    static let isAppleSignInEnabled = true

    static let googleClientID =
        "REPLACE_ME.apps.googleusercontent.com"

    static var isGoogleConfigured: Bool {
        !googleClientID.hasPrefix("REPLACE_ME")
            && googleClientID.hasSuffix(".apps.googleusercontent.com")
    }

    static var googleRedirectScheme: String {
        let bare = googleClientID.replacingOccurrences(
            of: ".apps.googleusercontent.com", with: ""
        )
        return "com.googleusercontent.apps.\(bare)"
    }

    static var googleRedirectURI: String {
        "\(googleRedirectScheme):/oauth2redirect"
    }

    static let googleAuthorizationEndpoint = "https://accounts.google.com/o/oauth2/v2/auth"
    static let googleTokenEndpoint = "https://oauth2.googleapis.com/token"
    static let googleScopes = "openid email profile"
}

nonisolated enum Legal {
    static let termsURL = "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"
    static let privacyURL = "https://valuable-hacksaw-faa.notion.site/Planout-Privacy-Policy-3e87b7a2a4008038af8dd6cd4d7c58e4"
    static let supportEmail: String? = "planout.app@gmail.com"
}
