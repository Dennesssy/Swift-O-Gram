// !ai review
import Foundation
import Combine
import AuthenticationServices
import AppKit
import CryptoKit

@MainActor
final class InstagramAuthService: NSObject, ObservableObject {
    static let shared = InstagramAuthService()

    @Published private(set) var accessToken: String = (try? Keychain.get("ig_access_token")) ?? ""
    @Published private(set) var businessId: String = UserDefaults.standard.string(forKey: "ig_business_id") ?? ""
    @Published private(set) var isLoggingIn = false

    var isLoggedIn: Bool { !accessToken.isEmpty && !businessId.isEmpty }

    // Persist values
    func save(accessToken: String, businessId: String) {
        self.accessToken = accessToken
        self.businessId = businessId
        try? Keychain.set(accessToken, forKey: "ig_access_token")
        UserDefaults.standard.set(businessId, forKey: "ig_business_id")
    }

    func logout() {
        accessToken = ""
        businessId = ""
    try? Keychain.delete("ig_access_token")
        UserDefaults.standard.removeObject(forKey: "ig_business_id")
    }

    // MARK: - Login helpers
    // Full Facebook Login uses OAuth and requires a redirect URI scheme.
    // We provide a help page and a stub for ASWebAuthenticationSession for future wiring.

    func openLoginHelp() {
        if let url = URL(string: "https://developers.facebook.com/docs/instagram-api/getting-started") {
            NSWorkspace.shared.open(url)
        }
    }

    private var currentSession: ASWebAuthenticationSession?

    func startLoginViaBrowser(authURL: URL, callbackScheme: String, completion: @escaping (Result<URL, Error>) -> Void) {
        isLoggingIn = true
        let session = ASWebAuthenticationSession(url: authURL, callbackURLScheme: callbackScheme) { [weak self] url, error in
            Task { @MainActor in
                self?.isLoggingIn = false
                if let error = error { completion(.failure(error)); return }
                guard let url = url else {
                    completion(.failure(NSError(domain: "IGAuth", code: -1, userInfo: [NSLocalizedDescriptionKey: "Missing callback URL"])));
                    return
                }
                completion(.success(url))
            }
        }
        session.prefersEphemeralWebBrowserSession = true
        self.currentSession = session
        _ = session.start()
    }

    // MARK: - Server-assisted OAuth (production-ready scaffold)
    // Expects a companion auth server providing routes:
    //   GET /auth/start?state=STATE -> redirects to Facebook OAuth dialog
    //   GET /auth/callback?code=...&state=... -> exchanges code -> long-lived token, fetches business id, issues one-time OTP and redirects to swiftogram://auth-complete?ot=OTP&state=STATE
    //   GET /auth/token?ot=OTP -> returns JSON { access_token, business_id }
    // Configure APP_ID/APP_SECRET and redirect URL on the server. Client never sees the secret.

    private let defaultAuthServerBase = URL(string: "http://localhost:3000")! // Change to deployed server in production

    func beginServerOAuth(baseURL: URL? = nil,
                          callbackScheme: String = "swiftogram",
                          completion: @escaping (Result<Void, Error>) -> Void) {
        let base = baseURL ?? defaultAuthServerBase
        let state = randomState()
        guard let startURL = URL(string: "/auth/start?state=\(state)", relativeTo: base) else {
            completion(.failure(NSError(domain: "IGAuth", code: -2, userInfo: [NSLocalizedDescriptionKey: "Bad auth start URL"])))
            return
        }
        startLoginViaBrowser(authURL: startURL, callbackScheme: callbackScheme) { [weak self] result in
            switch result {
            case .failure(let err):
                completion(.failure(err))
            case .success(let callbackURL):
                // Expect swiftogram://auth-complete?ot=...&state=...
                guard let comps = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false) else {
                    completion(.failure(NSError(domain: "IGAuth", code: -3, userInfo: [NSLocalizedDescriptionKey: "Malformed callback URL"]))); return
                }
                let items = comps.queryItems ?? []
                let otp = items.first { $0.name == "ot" }?.value
                let returnedState = items.first { $0.name == "state" }?.value
                guard returnedState == state, let otp = otp else {
                    completion(.failure(NSError(domain: "IGAuth", code: -4, userInfo: [NSLocalizedDescriptionKey: "State/OTP mismatch"]))); return
                }
                Task { @MainActor in
                    do {
                        let tokenURL = URL(string: "/auth/token?ot=\(otp)", relativeTo: base)!
                        let (data, response) = try await URLSession.shared.data(from: tokenURL)
                        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                            throw NSError(domain: "IGAuth", code: -5, userInfo: [NSLocalizedDescriptionKey: "Token fetch failed"])
                        }
                        struct Payload: Decodable { let access_token: String; let business_id: String }
                        let payload = try JSONDecoder().decode(Payload.self, from: data)
                        self?.save(accessToken: payload.access_token, businessId: payload.business_id)
                        completion(.success(()))
                    } catch {
                        completion(.failure(error))
                    }
                }
            }
        }
    }

    private func randomState() -> String {
        let uuid = UUID().uuidString
        // Hash the UUID for a compact random state token
        if let data = uuid.data(using: .utf8) {
            let digest = SHA256.hash(data: data)
            return digest.compactMap { String(format: "%02x", $0) }.joined().prefix(32).description
        }
        return uuid.replacingOccurrences(of: "-", with: "")
    }
}
