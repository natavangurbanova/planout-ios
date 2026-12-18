//
//  GoogleAuthenticator.swift
//  Planout
//

import AuthenticationServices
import CryptoKit
import Foundation

nonisolated struct GoogleSignInResult: Sendable {
    let userID: String
    let email: String?
    let displayName: String?
    let idToken: String
    let refreshToken: String?
}

typealias WebAuthPresenter = @MainActor (URL, String) async throws -> URL

@MainActor
enum GoogleAuthenticator {

    static func signIn(presenting present: WebAuthPresenter) async throws -> GoogleSignInResult {
        guard AuthConfig.isGoogleConfigured else { throw AuthError.googleNotConfigured }

        let verifier = Self.randomURLSafeString(byteCount: 48)
        let state = Self.randomURLSafeString(byteCount: 24)
        let nonce = Self.randomURLSafeString(byteCount: 24)

        let authorizationURL = try Self.authorizationURL(
            verifier: verifier, state: state, nonce: nonce
        )
        let callback = try await callback(for: authorizationURL, presenting: present)
        let code = try Self.authorizationCode(from: callback, expectedState: state)

        let tokens = try await Self.exchange(code: code, verifier: verifier)
        let claims = try IDTokenClaims(jwt: tokens.idToken)

        guard claims.nonce == nonce else { throw AuthError.stateMismatch }

        return GoogleSignInResult(
            userID: claims.sub,
            email: claims.email,
            displayName: claims.name,
            idToken: tokens.idToken,
            refreshToken: tokens.refreshToken
        )
    }

    private static func authorizationURL(
        verifier: String, state: String, nonce: String
    ) throws -> URL {
        guard var components = URLComponents(string: AuthConfig.googleAuthorizationEndpoint) else {
            throw AuthError.invalidCallback
        }

        components.queryItems = [
            URLQueryItem(name: "client_id", value: AuthConfig.googleClientID),
            URLQueryItem(name: "redirect_uri", value: AuthConfig.googleRedirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: AuthConfig.googleScopes),
            URLQueryItem(name: "code_challenge", value: codeChallenge(for: verifier)),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "nonce", value: nonce),
            URLQueryItem(name: "access_type", value: "offline"),
        ]

        guard let url = components.url else { throw AuthError.invalidCallback }
        return url
    }

    private static func callback(for url: URL, presenting present: WebAuthPresenter) async throws -> URL {
        do {
            return try await present(url, AuthConfig.googleRedirectScheme)
        } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
            throw AuthError.canceled
        } catch {
            throw AuthError.providerRejected(error.localizedDescription)
        }
    }

    private static func authorizationCode(from callback: URL, expectedState: String) throws -> String {
        guard let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems else {
            throw AuthError.invalidCallback
        }

        func value(_ name: String) -> String? {
            items.first { $0.name == name }?.value
        }

        if let error = value("error") {
            throw error == "access_denied"
                ? AuthError.canceled
                : AuthError.providerRejected("Google declined the sign-in (\(error)).")
        }
        guard value("state") == expectedState else { throw AuthError.stateMismatch }
        guard let code = value("code") else { throw AuthError.invalidCallback }

        return code
    }

    private struct TokenResponse: Decodable {
        let idToken: String
        let refreshToken: String?

        enum CodingKeys: String, CodingKey {
            case idToken = "id_token"
            case refreshToken = "refresh_token"
        }
    }

    private static func exchange(code: String, verifier: String) async throws -> TokenResponse {
        guard let url = URL(string: AuthConfig.googleTokenEndpoint) else {
            throw AuthError.invalidCallback
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        var body = URLComponents()
        body.queryItems = [
            URLQueryItem(name: "client_id", value: AuthConfig.googleClientID),
            URLQueryItem(name: "code", value: code),
            URLQueryItem(name: "code_verifier", value: verifier),
            URLQueryItem(name: "grant_type", value: "authorization_code"),
            URLQueryItem(name: "redirect_uri", value: AuthConfig.googleRedirectURI),
        ]
        request.httpBody = body.percentEncodedQuery.map { Data($0.utf8) }

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else { throw AuthError.invalidCallback }
        guard (200..<300).contains(http.statusCode) else {
            throw AuthError.tokenExchangeFailed(status: http.statusCode)
        }
        guard let tokens = try? JSONDecoder().decode(TokenResponse.self, from: data) else {
            throw AuthError.malformedIdentityToken
        }

        return tokens
    }

    static func revoke(_ token: String) async {
        guard let url = URL(string: "https://oauth2.googleapis.com/revoke") else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        var body = URLComponents()
        body.queryItems = [URLQueryItem(name: "token", value: token)]
        request.httpBody = body.percentEncodedQuery.map { Data($0.utf8) }

        _ = try? await URLSession.shared.data(for: request)
    }

    private static func codeChallenge(for verifier: String) -> String {
        Data(SHA256.hash(data: Data(verifier.utf8))).base64URLEncoded
    }

    private static func randomURLSafeString(byteCount: Int) -> String {
        var bytes = [UInt8](repeating: 0, count: byteCount)
        if SecRandomCopyBytes(kSecRandomDefault, byteCount, &bytes) != errSecSuccess {
            bytes = (0..<byteCount).map { _ in UInt8.random(in: .min ... .max) }
        }
        return Data(bytes).base64URLEncoded
    }
}

private struct IDTokenClaims: Decodable {
    let sub: String
    let email: String?
    let name: String?
    let nonce: String?

    init(jwt: String) throws {
        let segments = jwt.split(separator: ".")
        guard segments.count == 3,
              let payload = Data(base64URLEncoded: String(segments[1])),
              let claims = try? JSONDecoder().decode(Self.self, from: payload)
        else {
            throw AuthError.malformedIdentityToken
        }
        self = claims
    }
}

extension Data {
    var base64URLEncoded: String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    init?(base64URLEncoded string: String) {
        var base64 = string
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        base64 += String(repeating: "=", count: (4 - base64.count % 4) % 4)

        guard let data = Data(base64Encoded: base64) else { return nil }
        self = data
    }
}
