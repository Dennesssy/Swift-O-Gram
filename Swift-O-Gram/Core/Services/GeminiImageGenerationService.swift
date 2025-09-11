//
//  GeminiImageGenerationService.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import Foundation
#if os(macOS)
import AppKit
#else
import UIKit
#endif

public final class GeminiImageGenerationService: ImageGenerationService {
    public init() {}
    
    public func generate(_ request: GenerationRequest, apiKey: String) async throws -> GenerationResult {
        guard !apiKey.isEmpty else {
            throw ImageGenError.notConfigured
        }
        
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-image-preview:generateContent?key=\(apiKey)") else {
            throw ImageGenError.notConfigured
        }
        
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let requestBody: [String: Any] = [
            "contents": [
                "parts": [
                    [
                        "text": request.prompt
                    ]
                ]
            ],
            "generation_config": [
                "sampleCount": 1,
                "sampleStyle": "DEFAULT"
            ]
        ]
        
        urlRequest.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        
        let (data, response) = try await URLSession.shared.data(for: urlRequest)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ImageGenError.network(NSError(domain: "com.gemini", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response"]))
        }
        
        guard (200..<300).contains(httpResponse.statusCode) else {
            if httpResponse.statusCode == 401 {
                throw ImageGenError.notConfigured
            } else if httpResponse.statusCode == 429 {
                throw ImageGenError.network(NSError(domain: "com.gemini", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: "Rate limit exceeded"]))
            } else {
                throw ImageGenError.network(NSError(domain: "com.gemini", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: "API request failed with status \(httpResponse.statusCode)"]))
            }
        }
        
        // Parse the response
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = json["candidates"] as? [[String: Any]],
              let firstCandidate = candidates.first,
              let content = firstCandidate["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]],
              let firstPart = parts.first,
              let inlineData = firstPart["inlineData"] as? [String: Any],
              let mimeType = inlineData["mimeType"] as? String,
              let imageDataString = inlineData["data"] as? String,
              let imageData = Data(base64Encoded: imageDataString) else {
            throw ImageGenError.invalidImage
        }
        
        guard let image = PlatformImage(data: imageData) else {
            throw ImageGenError.invalidImage
        }
        
        return GenerationResult(image: image, metadata: ["prompt": request.prompt, "mimeType": mimeType])
    }
}
