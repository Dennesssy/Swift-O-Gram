// !ai review
//
//  Hashtags.swift
//  Swift-O-Gram
//
//  Created by GitHub Copilot on 8/20/25.
//

import Foundation

enum HashtagMentionParser {
    struct Result: Equatable {
        var hashtags: [String]
        var mentions: [String]
    }

    /// Parse a caption for hashtags (#tag) and mentions (@user).
    /// - Parameter text: Input caption
    /// - Returns: Lowercased tags and mentions without leading markers
    static func parse(_ text: String) -> Result {
        let tokens = text.split(whereSeparator: { $0.isWhitespace || $0.isNewline })
        var hashtags: [String] = []
        var mentions: [String] = []
        for raw in tokens {
            if raw.hasPrefix("#") {
                let tag = raw.dropFirst().trimmingCharacters(in: .punctuationCharacters).lowercased()
                if !tag.isEmpty { hashtags.append(tag) }
            } else if raw.hasPrefix("@") {
                let user = raw.dropFirst().trimmingCharacters(in: .punctuationCharacters).lowercased()
                if !user.isEmpty { mentions.append(user) }
            }
        }
        return .init(hashtags: hashtags, mentions: mentions)
    }
}
