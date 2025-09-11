// !ai review
import Foundation

public struct InstagramMediaContainer: Codable {
    public let id: String
}

public protocol InstagramService {
    func isConfigured() -> Bool
    func configure(accessToken: String, instagramBusinessAccountId: String)
    /// Lightweight config check that simulates an API reachability/auth test.
    func verifyAccess() async throws
    func createMediaContainer(imageUrl: URL, caption: String) async throws -> InstagramMediaContainer
    func publishContainer(containerId: String) async throws
}

public enum InstagramServiceError: Error, LocalizedError {
    case notConfigured
    case network(Error)
    case invalidResponse
    public var errorDescription: String? {
        switch self {
        case .notConfigured: return "Instagram service is not configured."
        case .network(let e): return e.localizedDescription
        case .invalidResponse: return "Invalid response from Instagram Graph API"
        }
    }
}

public final class StubInstagramService: InstagramService {
    private var configured = false
    public init() {}
    public func isConfigured() -> Bool { configured }
    public func configure(accessToken: String, instagramBusinessAccountId: String) {
        configured = !accessToken.isEmpty && !instagramBusinessAccountId.isEmpty
    }
    public func verifyAccess() async throws {
        guard configured else { throw InstagramServiceError.notConfigured }
        try await Task.sleep(nanoseconds: 150_000_000)
    }
    public func createMediaContainer(imageUrl: URL, caption: String) async throws -> InstagramMediaContainer {
        guard configured else { throw InstagramServiceError.notConfigured }
        try await Task.sleep(nanoseconds: 200_000_000)
        return InstagramMediaContainer(id: UUID().uuidString)
    }
    public func publishContainer(containerId: String) async throws {
        guard configured else { throw InstagramServiceError.notConfigured }
        _ = containerId
        try await Task.sleep(nanoseconds: 200_000_000)
    }
}

// MARK: - Real Instagram Graph API client (requires valid token + business ID)

public final class RealInstagramService: InstagramService {
    private var accessToken: String?
    private var businessId: String?

    public init() {}

    public func isConfigured() -> Bool { !(accessToken ?? "").isEmpty && !(businessId ?? "").isEmpty }

    public func configure(accessToken: String, instagramBusinessAccountId: String) {
        self.accessToken = accessToken
        self.businessId = instagramBusinessAccountId
    }

    public func verifyAccess() async throws {
        guard let token = accessToken, let bid = businessId, !token.isEmpty, !bid.isEmpty else {
            throw InstagramServiceError.notConfigured
        }
        guard var comps = URLComponents(string: "https://graph.facebook.com/v20.0/\(bid)") else {
            throw InstagramServiceError.invalidResponse
        }
        comps.queryItems = [
            .init(name: "fields", value: "id,username"),
            .init(name: "access_token", value: token)
        ]
    guard let url = comps.url else { throw InstagramServiceError.invalidResponse }
    let (data, resp) = try await URLSession.shared.data(from: url)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw InstagramServiceError.invalidResponse
        }
        // Minimal validation of expected fields
        struct Me: Decodable { let id: String; let username: String? }
        _ = try JSONDecoder().decode(Me.self, from: data)
    }

    public func createMediaContainer(imageUrl: URL, caption: String) async throws -> InstagramMediaContainer {
        guard let token = accessToken, let bid = businessId, !token.isEmpty, !bid.isEmpty else {
            throw InstagramServiceError.notConfigured
        }
        guard let mediaURL = URL(string: "https://graph.facebook.com/v20.0/\(bid)/media") else {
            throw InstagramServiceError.invalidResponse
        }
        var req = URLRequest(url: mediaURL)
        req.httpMethod = "POST"
        let body = [
            "image_url": imageUrl.absoluteString,
            "caption": caption,
            "access_token": token
        ]
        req.httpBody = body.percentEncoded()
        req.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw InstagramServiceError.invalidResponse
        }
        return try JSONDecoder().decode(InstagramMediaContainer.self, from: data)
    }

    public func publishContainer(containerId: String) async throws {
        guard let token = accessToken, let bid = businessId, !token.isEmpty, !bid.isEmpty else {
            throw InstagramServiceError.notConfigured
        }
        guard let publishURL = URL(string: "https://graph.facebook.com/v20.0/\(bid)/media_publish") else {
            throw InstagramServiceError.invalidResponse
        }
        var req = URLRequest(url: publishURL)
        req.httpMethod = "POST"
        let body = [
            "creation_id": containerId,
            "access_token": token
        ]
        req.httpBody = body.percentEncoded()
        req.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
        let (_, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw InstagramServiceError.invalidResponse
        }
    }
}

private extension Dictionary where Key == String, Value == String {
    func percentEncoded() -> Data? {
        map { key, value in
            let k = key.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? key
            let v = value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? value
            return "\(k)=\(v)"
        }
        .joined(separator: "&")
        .data(using: .utf8)
    }
}
