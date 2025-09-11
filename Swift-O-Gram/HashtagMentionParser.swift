//
//  HashtagMentionParser.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import Foundation

struct HashtagMentionParser {
    struct ParsedResult {
        let hashtags: [String]
        let mentions: [String]
    }
    
    static func parse(_ text: String) -> ParsedResult {
        let hashtagRegex = try! NSRegularExpression(pattern: "#([a-zA-Z0-9_]+)")
        let mentionRegex = try! NSRegularExpression(pattern: "@([a-zA-Z0-9_]+)")
        
        let nsText = text as NSString
        
        let hashtagMatches = hashtagRegex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
        let mentionMatches = mentionRegex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
        
        let hashtags = hashtagMatches.map { nsText.substring(with: $0.range(at: 1)) }
        let mentions = mentionMatches.map { nsText.substring(with: $0.range(at: 1)) }
        
        return ParsedResult(hashtags: hashtags, mentions: mentions)
    }
}