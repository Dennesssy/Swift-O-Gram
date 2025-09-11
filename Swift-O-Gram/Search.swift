//
//  Search.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import Foundation
import SwiftUI

enum SearchScopeField {
    case all
    case hashtags
    case mentions
}

struct SearchQuery {
    let text: String
    let sort: AppState.SearchSortMode
}

struct SearchQueryParser {
    static func parse(_ query: String) -> SearchQuery {
        // For simplicity, we'll just return the query text and default sort mode
        // In a real implementation, you might parse sort directives from the query
        return SearchQuery(text: query, sort: .newest)
    }
}

struct SearchMatcher {
    static func matches(post: Post, filters: SearchQuery, scope: SearchScopeField) -> Bool {
        let searchText = filters.text.lowercased()
        
        // If no search text, match all posts
        if searchText.isEmpty {
            return true
        }
        
        switch scope {
        case .all:
            // Search in caption, hashtags, and mentions
            return post.caption.lowercased().contains(searchText)
        case .hashtags:
            // Search only in hashtags
            let parsed = HashtagMentionParser.parse(post.caption)
            return parsed.hashtags.contains { $0.lowercased().contains(searchText) }
        case .mentions:
            // Search only in mentions
            let parsed = HashtagMentionParser.parse(post.caption)
            return parsed.mentions.contains { $0.lowercased().contains(searchText) }
        }
    }
    
    static func sortPosts(_ posts: [Post], by sortMode: AppState.SearchSortMode) -> [Post] {
        switch sortMode {
        case .newest:
            return posts.sorted { $0.createdAt > $1.createdAt }
        case .oldest:
            return posts.sorted { $0.createdAt < $1.createdAt }
        case .topLikes:
            return posts.sorted { $0.likeCount > $1.likeCount }
        case .mostComments:
            return posts.sorted { $0.comments.count > $1.comments.count }
        case .liked:
            return posts.filter { $0.isLikedByMe }
        }
    }
    
    static func highlightedCaption(for post: Post, filters: SearchQuery, scope: SearchScopeField) -> AttributedString {
        var attributedString = AttributedString(post.caption)
        
        // Highlight search text if it exists
        let searchText = filters.text.lowercased()
        if !searchText.isEmpty {
            // Simple highlighting - in a real implementation you might want more sophisticated matching
            let range = attributedString.range(of: searchText, options: .caseInsensitive)
            if let range = range {
                attributedString[range].backgroundColor = .yellow
            }
        }
        
        return attributedString
    }
}