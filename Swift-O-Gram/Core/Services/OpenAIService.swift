//
//  OpenAIService.swift
//  Swift-O-Gram
//
//  Created by Gemini on 8/23/25.
//

import Foundation
#if os(macOS)
import AppKit
#else
import UIKit
#endif

// MARK: - OpenAI Image Generation Service

public final class OpenAIImageGenerationService: ImageGenerationService {
    public init() {}

    public func generate(_ request: GenerationRequest, apiKey: String) async throws -> GenerationResult {
        guard let url = URL(string: "https://api.openai.com/v1/images/generations") else {
            throw ImageGenError.notConfigured
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let requestBody: [String: Any] = [
            "prompt": request.prompt,
            "n": 1,
            "size": "\(request.width)x\(request.height)"
        ]

        urlRequest.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        let (data, response) = try await URLSession.shared.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse, (200..<300).contains(httpResponse.statusCode) else {
            throw ImageGenError.network(NSError(domain: "com.openai", code: (response as? HTTPURLResponse)?.statusCode ?? -1, userInfo: [NSLocalizedDescriptionKey: "Failed to generate image"]))
        }

        let result = try JSONDecoder().decode(OpenAIImageGenerationResponse.self, from: data)

        guard let imageURLString = result.data.first?.url, let imageURL = URL(string: imageURLString) else {
            throw ImageGenError.invalidImage
        }

        let (imageData, _) = try await URLSession.shared.data(from: imageURL)

        guard let image = PlatformImage(data: imageData) else {
            throw ImageGenError.invalidImage
        }

        return GenerationResult(image: image, metadata: ["prompt": request.prompt])
    }

    // New: Use GPT image model endpoint (model param chosen in settings)
    public func generateWithGPTImageModel(_ request: GenerationRequest, apiKey: String) async throws -> GenerationResult {
        // Determine model from UserDefaults (default to gpt-image-1)
        let model = UserDefaults.standard.string(forKey: "ImageModel") ?? "gpt-image-1"
        // Example endpoint — adapt if provider path differs
        guard let url = URL(string: "https://api.openai.com/v1/images/generate") else {
            throw ImageGenError.notConfigured
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": model,
            "prompt": request.prompt,
            "size": "\(request.width)x\(request.height)",
            "n": 1
        ]

        urlRequest.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: urlRequest)
        guard let httpResp = response as? HTTPURLResponse, (200..<300).contains(httpResp.statusCode) else {
            throw ImageGenError.network(NSError(domain: "com.openai", code: (response as? HTTPURLResponse)?.statusCode ?? -1, userInfo: [NSLocalizedDescriptionKey: "Failed to generate image"]))
        }

        // Try to decode a response with 'data' -> 'b64_json' or 'url' patterns
        if let decoded = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let arr = decoded["data"] as? [[String: Any]], let first = arr.first {
            if let b64 = first["b64_json"] as? String, let imageData = Data(base64Encoded: b64) {
                if let image = NSImage(data: imageData) {
                    return GenerationResult(image: image, metadata: ["prompt": request.prompt])
                }
            }
            if let urlStr = first["url"] as? String, let imageURL = URL(string: urlStr) {
                let (imgData, _) = try await URLSession.shared.data(from: imageURL)
                if let image = PlatformImage(data: imgData) {
                    return GenerationResult(image: image, metadata: ["prompt": request.prompt])
                }
            }
        }

        throw ImageGenError.invalidImage
    }
}

private struct OpenAIImageGenerationResponse: Codable {
    struct ImageData: Codable {
        let url: String
    }
    let data: [ImageData]
}

// MARK: - Prompt Logger

public final class PromptLogger {
    private let logFileURL: URL

    public init() {
        let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.logFileURL = documentsDirectory.appendingPathComponent("image_generation_log.jsonl")
    }

    public func log(prompt: String, parameters: [String: Any]) {
        let logEntry: [String: Any] = [
            "timestamp": ISO8601DateFormatter().string(from: Date()),
            "prompt": prompt,
            "parameters": parameters
        ]

        guard let jsonData = try? JSONSerialization.data(withJSONObject: logEntry, options: []) else {
            return
        }

        if var data = try? Data(contentsOf: logFileURL) {
            data.append(jsonData)
            data.append("\n".data(using: .utf8)!)
            try? data.write(to: logFileURL)
        } else {
            var initialData = jsonData
            initialData.append("\n".data(using: .utf8)!)
            try? initialData.write(to: logFileURL)
        }
    }
}
