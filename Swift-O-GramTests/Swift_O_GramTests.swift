// !ai review
//
//  Swift_O_GramTests.swift
//  Swift-O-GramTests
//
//  Created by Dennis Stewart Jr. on 8/20/25.
//

import Testing
import Foundation
@testable import Swift_O_Gram

struct Swift_O_GramTests {

    @Test func example() async throws {
        // Write your test here and use APIs like `#expect(...)` to check expected conditions.
    }
    
    @Test func hashtagMentionParsing() throws {
        let text = "Coffee with @Alex! Loving the #SwiftUI #macOS vibes."
        let result = HashtagMentionParser.parse(text)
        #expect(result.mentions.contains("alex"))
        #expect(result.hashtags.contains("swiftui"))
        #expect(result.hashtags.contains("macos"))
    }

    @MainActor @Test func searchQueryParseAndMatch() throws {
        // Build two sample posts
        let me = User.sample("me", hue: 0.33)
        let u1 = User.sample("sam", hue: 0.12)
        let p1 = Post.makePlaceholder(author: u1, caption: "Lovely sunset at the beach #sunset #vacation @alex", seed: 1, likes: 10)
        var p2 = Post.makePlaceholder(author: me, caption: "Coding SwiftUI all night #swiftui", seed: 2, likes: 50, liked: true)
        p2.comments = [Comment(id: UUID(), user: me, text: "Nice", createdAt: Date())]

        // Parse a complex query
        let filters = SearchQueryParser.parse("#swiftui from:me minlikes:10 liked:yes sort:likes")
        #expect(filters.hashtags == ["swiftui"]) 
        #expect(filters.author == "me")
        #expect(filters.minLikes == 10)
        #expect(filters.likedOnly == true)
        #expect(filters.sort == .topLikes)

        // Match
    let matchP2 = SearchMatcher.matches(post: p2, filters: filters, scope: .all)
    let matchP1 = SearchMatcher.matches(post: p1, filters: filters, scope: .all)
    #expect(matchP2)
    #expect(!matchP1)

        // Sort
        let sorted = SearchMatcher.sortPosts([p1, p2], by: .topLikes)
    let firstID = sorted.first?.id
    #expect(firstID == p2.id)
    }

}
