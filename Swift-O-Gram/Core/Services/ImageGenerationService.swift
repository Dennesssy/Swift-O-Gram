// !ai review
import Foundation
#if os(macOS)
import AppKit
#else
import UIKit
#endif

public enum ImageGenMode: String, Codable {
    case textToImage
    case imageToImage
    case inpaint
}

public struct GenerationRequest: Codable {
    public var mode: ImageGenMode
    public var prompt: String
    public var width: Int
    public var height: Int
    public var strength: Double? // for img2img
    public var seed: Int?
    public init(mode: ImageGenMode, prompt: String, width: Int = 1024, height: Int = 1024, strength: Double? = nil, seed: Int? = nil) {
        self.mode = mode
        self.prompt = prompt
        self.width = width
        self.height = height
        self.strength = strength
        self.seed = seed
    }
}

public struct GenerationResult {
    public var image: PlatformImage
    public var metadata: [String: String]
}

public protocol ImageGenerationService {
    func generate(_ request: GenerationRequest, apiKey: String) async throws -> GenerationResult
}

public enum ImageGenError: Error, LocalizedError {
    case notConfigured
    case network(Error)
    case invalidImage
    public var errorDescription: String? {
        switch self {
        case .notConfigured: return "Image generation is not configured. Add an API key in Settings."
        case .network(let err): return "Network error: \(err.localizedDescription)"
        case .invalidImage: return "Provider returned an invalid image."
        }
    }
}

public final class StubImageGenerationService: ImageGenerationService {
    public init() {}
    public func generate(_ request: GenerationRequest, apiKey: String) async throws -> GenerationResult {
        // Produce a tiny placeholder image as a stub
        #if os(macOS)
        let size = NSSize(width: request.width, height: request.height)
        let nsImage = NSImage(size: size)
        nsImage.lockFocus()
        NSColor.windowBackgroundColor.setFill()
        NSBezierPath(rect: NSRect(origin: .zero, size: size)).fill()
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 36, weight: .semibold),
            .foregroundColor: NSColor.labelColor
        ]
        let text = NSString(string: "Stub\n\(request.prompt)")
        text.draw(at: NSPoint(x: 24, y: size.height - 80), withAttributes: attributes)
        nsImage.unlockFocus()
        try await Task.sleep(nanoseconds: 300_000_000)
        return GenerationResult(image: nsImage, metadata: ["mode": request.mode.rawValue])
        #else
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: request.width, height: request.height))
        let uiImage = renderer.image { ctx in
            UIColor.systemBackground.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: request.width, height: request.height))
            let paragraphStyle = NSMutableParagraphStyle()
            paragraphStyle.alignment = .left
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 24, weight: .semibold),
                .foregroundColor: UIColor.label,
                .paragraphStyle: paragraphStyle
            ]
            let str = "Stub\n\(request.prompt)" as NSString
            str.draw(at: CGPoint(x: 16, y: 16), withAttributes: attrs)
        }
        try await Task.sleep(nanoseconds: 300_000_000)
        return GenerationResult(image: uiImage, metadata: ["mode": request.mode.rawValue])
        #endif
    }
}
