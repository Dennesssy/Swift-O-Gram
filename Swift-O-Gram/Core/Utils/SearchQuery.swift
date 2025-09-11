// !ai review
//
//  SearchQuery.swift
//  Swift-O-Gram
//
//  Created by GitHub Copilot on 8/21/25.
//

import Foundation
import SwiftUI

enum SearchSortMode: String, CaseIterable, Identifiable, Codable {
    case newest, oldest, topLikes, mostComments, liked
    var id: String { rawValue }
}

struct SearchFilters: Equatable {
    var terms: [String] = []            // free text terms (lowercased)
    var phrases: [String] = []          // quoted phrases
    var hashtags: [String] = []         // without '#'
    var mentions: [String] = []         // without '@'
    var author: String? = nil           // username without '@'
    var likedOnly: Bool = false
    var minLikes: Int? = nil
    var minComments: Int? = nil
    var sinceDate: Date? = nil          // inclusive
    var beforeDate: Date? = nil         // inclusive
    var sort: SearchSortMode = .newest
}

enum SearchScopeField: String {
    case all, hashtags, mentions
}

enum SearchQueryParser {
    // Simple YYYY-MM-DD parser
    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd"
        df.timeZone = TimeZone(secondsFromGMT: 0)
        return df
    }()

    static func parse(_ query: String) -> SearchFilters {
        var f = SearchFilters()
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return f }

        // Tokenize respecting quotes
        var tokens: [String] = []
        var current = ""
        var inQuotes = false
        for ch in q {
            if ch == "\"" { inQuotes.toggle(); continue }
            if ch.isWhitespace && !inQuotes {
                if !current.isEmpty { tokens.append(current); current.removeAll() }
            } else {
                current.append(ch)
            }
        }
        if !current.isEmpty { tokens.append(current) }

        for raw in tokens {
            let t = raw.lowercased()
            if t.hasPrefix("#") {
                let tag = String(t.dropFirst())
                if !tag.isEmpty { f.hashtags.append(tag) }
                continue
            }
            if t.hasPrefix("@") {
                let m = String(t.dropFirst())
                if !m.isEmpty { f.mentions.append(m) }
                continue
            }
            if t.hasPrefix("from:") {
                let name = String(t.dropFirst(5))
                if !name.isEmpty { f.author = name }
                continue
            }
            if t == "liked:yes" || t == "liked:true" { f.likedOnly = true; continue }
            if t.hasPrefix("minlikes:") {
                if let v = Int(t.replacingOccurrences(of: "minlikes:", with: "")) { f.minLikes = v }
                continue
            }
            if t.hasPrefix("mincomments:") {
                if let v = Int(t.replacingOccurrences(of: "mincomments:", with: "")) { f.minComments = v }
                continue
            }
            if t.hasPrefix("since:") {
                let s = String(t.dropFirst(6))
                if let d = dateFormatter.date(from: s) { f.sinceDate = d }
                continue
            }
            if t.hasPrefix("before:") {
                let s = String(t.dropFirst(7))
                if let d = dateFormatter.date(from: s) { f.beforeDate = d }
                continue
            }
            if t.hasPrefix("sort:") {
                let s = String(t.dropFirst(5))
                switch s {
                case "new", "newest": f.sort = .newest
                case "old", "oldest": f.sort = .oldest
                case "top", "likes": f.sort = .topLikes
                case "comments": f.sort = .mostComments
                case "liked": f.sort = .liked
                default: break
                }
                continue
            }
            // If token contained spaces originally it would be a quoted phrase, but our tokenizer keeps them intact.
            if raw.contains(" ") { f.phrases.append(raw.lowercased()) }
            else { f.terms.append(t) }
        }
        return f
    }
}

enum SearchMatcher {
    static func matches(post: Post, filters: SearchFilters, scope: SearchScopeField = .all) -> Bool {
        // Author
        if let a = filters.author, post.author.username.lowercased() != a { return false }
        // Liked
        if filters.likedOnly && !post.isLikedByMe { return false }
        // Likes/comments minimums
        if let minL = filters.minLikes, post.likeCount < minL { return false }
        if let minC = filters.minComments, post.comments.count < minC { return false }
        // Dates (compare by day granularity)
        if let since = filters.sinceDate, post.createdAt < since { return false }
        if let before = filters.beforeDate, post.createdAt > before { return false }

        // Caption analysis
        let captionLower = post.caption.lowercased()
        let parsed = HashtagMentionParser.parse(post.caption)

        // Field scoping rules
        func textHit() -> Bool {
            // All phrases must be present
            for p in filters.phrases { if !captionLower.contains(p) { return false } }
            // All terms must be present
            for t in filters.terms { if !captionLower.contains(t) { return false } }
            return true
        }

        switch scope {
        case .all:
            var ok = true
            if !(filters.terms.isEmpty && filters.phrases.isEmpty) { ok = ok && textHit() }
            if !filters.hashtags.isEmpty { ok = ok && filters.hashtags.allSatisfy { parsed.hashtags.contains($0) } }
            if !filters.mentions.isEmpty { ok = ok && filters.mentions.allSatisfy { parsed.mentions.contains($0) } }
            return ok
        case .hashtags:
            if !filters.hashtags.isEmpty { return filters.hashtags.allSatisfy { parsed.hashtags.contains($0) } }
            // If no explicit # terms, fall back to any term matching a hashtag token
            if !(filters.terms.isEmpty && filters.phrases.isEmpty) {
                let ht = Set(parsed.hashtags)
                let needed = Set(filters.terms)
                return needed.isSubset(of: ht)
            }
            return true
        case .mentions:
            if !filters.mentions.isEmpty { return filters.mentions.allSatisfy { parsed.mentions.contains($0) } }
            if !(filters.terms.isEmpty && filters.phrases.isEmpty) {
                let mt = Set(parsed.mentions)
                let needed = Set(filters.terms)
                return needed.isSubset(of: mt)
            }
            return true
        }
    }

    static func sortPosts(_ posts: [Post], by mode: SearchSortMode) -> [Post] {
        switch mode {
        case .newest: return posts.sorted { $0.createdAt > $1.createdAt }
        case .oldest: return posts.sorted { $0.createdAt < $1.createdAt }
        case .topLikes: return posts.sorted { ($0.likeCount, $0.createdAt) > ($1.likeCount, $1.createdAt) }
        case .mostComments: return posts.sorted { ($0.comments.count, $0.createdAt) > ($1.comments.count, $1.createdAt) }
        case .liked: return posts.sorted { ($0.isLikedByMe ? 1 : 0, $0.createdAt) > ($1.isLikedByMe ? 1 : 0, $1.createdAt) }
        }
    }

    // Highlight caption terms and hashtags/mentions
    static func highlightedCaption(for post: Post, filters: SearchFilters, scope: SearchScopeField = .all) -> AttributedString {
        var attr = AttributedString(post.caption)
        // Highlight text terms and phrases
        func applyHighlight(range: Range<String.Index>) {
            let nsRange = NSRange(range, in: post.caption)
            if let r = Range(nsRange, in: attr) {
                attr[r].backgroundColor = .yellow.opacity(0.35)
                attr[r].font = .body.bold()
            }
        }
        let lower = post.caption.lowercased()
        // Phrases first
        for phrase in filters.phrases {
            var searchRange: Range<String.Index>? = lower.startIndex..<lower.endIndex
            while let r = lower.range(of: phrase, options: [], range: searchRange) {
                let start = r.upperBound
                applyHighlight(range: r)
                searchRange = start..<lower.endIndex
            }
        }
        // Terms
        for term in filters.terms where term.count >= 2 {
            var searchRange: Range<String.Index>? = lower.startIndex..<lower.endIndex
            while let r = lower.range(of: term, options: [], range: searchRange) {
                let start = r.upperBound
                applyHighlight(range: r)
                searchRange = start..<lower.endIndex
            }
        }
        // Hashtags and mentions chips are rendered separately; optional inline highlight
        if scope != .mentions {
            for tag in filters.hashtags {
                let needle = "#" + tag
                var searchRange: Range<String.Index>? = lower.startIndex..<lower.endIndex
                while let r = lower.range(of: needle, options: [], range: searchRange) {
                    let start = r.upperBound
                    applyHighlight(range: r)
                    searchRange = start..<lower.endIndex
                }
            }
        }
        if scope != .hashtags {
            for m in filters.mentions {
                let needle = "@" + m
                var searchRange: Range<String.Index>? = lower.startIndex..<lower.endIndex
                while let r = lower.range(of: needle, options: [], range: searchRange) {
                    let start = r.upperBound
                    applyHighlight(range: r)
                    searchRange = start..<lower.endIndex
                }
            }
        }
        return attr
    }
}
