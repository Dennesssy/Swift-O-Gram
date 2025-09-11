// !ai review
import Foundation

public enum AIProvider: String, Codable, CaseIterable, Identifiable {
    case openAI
    case disabled
    public var id: String { rawValue }
}

public struct AIMessage: Codable, Equatable {
    public enum Role: String, Codable { case user, assistant, system }
    public var role: Role
    public var content: String
}

public protocol AIChatService {
    func send(messages: [AIMessage], apiKey: String) async throws -> [AIMessage]
}

public enum AIChatError: Error, LocalizedError {
    case notConfigured
    case network(Error)
    case badResponse
    case decoding
    public var errorDescription: String? {
        switch self {
        case .notConfigured: return "AI is not configured. Add an API key in Settings."
        case .network(let err): return "Network error: \(err.localizedDescription)"
        case .badResponse: return "Bad response from server."
        case .decoding: return "Could not parse server response."
        }
    }
}

public final class StubAIChatService: AIChatService {
    public init() {}
    public func send(messages: [AIMessage], apiKey: String) async throws -> [AIMessage] {
        // Stub echoes back the last user message with a friendly note
        let reply = messages.last.map { last -> AIMessage in
            AIMessage(role: .assistant, content: "(stub) You said: \(last.content)")
        } ?? AIMessage(role: .assistant, content: "(stub) Hello!")
        try await Task.sleep(nanoseconds: 250_000_000)
        return messages + [reply]
    }
}
