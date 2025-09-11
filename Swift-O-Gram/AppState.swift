// !ai review
//
//  AppState.swift
//  Swift-O-Gram
//
//  Created by GitHub Copilot on 8/20/25.
//

import Foundation
import SwiftUI
import Combine
import OSLog

// Global library sections (detached from any specific view to avoid circular references)
enum LibrarySection: String, CaseIterable, Identifiable {
    case allPhotos = "All Photos"
    case favorites = "Favorites"
    case myPosts = "My Posts"
    case messages = "Messages"
    case imageStudio = "Image Studio"
    var id: String { rawValue }
}

// Codable snapshot for persistence (kept non-isolated to avoid @MainActor conformance issues)
struct AppStateSnapshot: Codable {
    var me: User
    var posts: [Post]
    var stories: [Story]
}

@MainActor
final class AppState: ObservableObject {
    @Published var me: User
    @Published var posts: [Post]
    @Published var stories: [Story] = []
    // Search/filter state
    @Published var searchQuery: String = ""
    @Published var searchScope: SearchScope = .all
    @Published var sortMode: SearchSortMode = .newest
    // Library section filter for Sidebar/LibraryGrid
    @Published var libraryFilter: LibrarySection? = .allPhotos
    // Playback & audio controls
    @Published var autoplayVideos: Bool = UserDefaults.standard.bool(forKey: "autoplay_videos") {
        didSet { UserDefaults.standard.set(autoplayVideos, forKey: "autoplay_videos") }
    }
    @Published var isMuted: Bool = UserDefaults.standard.bool(forKey: "is_muted") {
        didSet { UserDefaults.standard.set(isMuted, forKey: "is_muted") }
    }
    private var cancellables: Set<AnyCancellable> = []

    init(me: User, posts: [Post]) {
        self.me = me
        self.posts = posts
        setupPersistence()
    }

    enum SearchScope: String, CaseIterable, Identifiable { case all, hashtags, mentions; var id: String { rawValue } }

    enum SearchSortMode: String, CaseIterable, Identifiable {
        case newest = "Newest"
        case oldest = "Oldest"
        case topLikes = "Top Likes"
        case mostComments = "Most Comments"
        case liked = "Liked"
        var id: String { rawValue }
    }

    var filteredPostIDs: [UUID] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return SearchMatcher.sortPosts(posts, by: sortMode).map { $0.id } }
        let filters = SearchQueryParser.parse(q)
        let scopeField: SearchScopeField = {
            switch searchScope { case .all: .all; case .hashtags: .hashtags; case .mentions: .mentions }
        }()
        let matched = posts.filter { SearchMatcher.matches(post: $0, filters: filters, scope: scopeField) }
        return SearchMatcher.sortPosts(matched, by: filters.sort == .newest ? sortMode : filters.sort).map { $0.id }
    }

    // Convenience to compute highlighted captions for UI if needed
    func highlightedCaption(for post: Post) -> AttributedString {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        let filters = SearchQueryParser.parse(q)
        let scopeField: SearchScopeField = {
            switch searchScope { case .all: .all; case .hashtags: .hashtags; case .mentions: .mentions }
        }()
        return SearchMatcher.highlightedCaption(for: post, filters: filters, scope: scopeField)
    }

    static func bootstrap() -> AppState {
        if let loaded = try? Self.loadFromDisk() {
            return loaded
        }
        let me = User.sample("denn", hue: 0.62)
        let u1 = User.sample("sam", hue: 0.12)
        let u2 = User.sample("alex", hue: 0.82)
        let sample = [
            Post.makePlaceholder(author: u1, caption: "Sunset vibes 🌅", seed: 2, likes: 24, liked: true),
            Post.makePlaceholder(author: u2, caption: "Coffee and code ☕️", seed: 5, likes: 12),
            Post.makePlaceholder(author: me, caption: "First post from Swift-O-Gram 🚀", seed: 7, likes: 50)
        ]
        let app = AppState(me: me, posts: sample)
        // Seed a few sample stories
        app.stories = [
            Story(author: u1, caption: "Morning run", imageData: nil, placeholderSeed: 11),
            Story(author: u2, caption: "Coffee break", imageData: nil, placeholderSeed: 23),
            Story(author: me, caption: "Hello Swift-O-Gram", imageData: nil, placeholderSeed: 31)
        ]
        return app
    }

    func toggleLike(_ post: Post) {
        guard let idx = posts.firstIndex(where: { $0.id == post.id }) else { return }
        posts[idx].isLikedByMe.toggle()
        posts[idx].likeCount += posts[idx].isLikedByMe ? 1 : -1
    }

    func addComment(_ text: String, to post: Post) {
        guard let idx = posts.firstIndex(where: { $0.id == post.id }) else { return }
        let c = Comment(id: UUID(), user: me, text: text, createdAt: Date())
        posts[idx].comments.append(c)
    }

    func createPost(imageData: Data?, caption: String) {
        let seed = Int.random(in: 0...10_000)
        let p = Post(
            id: UUID(),
            author: me,
            caption: caption,
            createdAt: Date(),
            imageData: imageData,
            placeholderSeed: seed,
            likeCount: 0,
            isLikedByMe: false,
            comments: []
        )
        posts.insert(p, at: 0)
    }

    func deletePost(_ post: Post) {
        posts.removeAll { $0.id == post.id }
    }

    func importImageURLs(_ urls: [URL]) async {
        // Perform file IO off the main actor to avoid UI stalls
        for url in urls {
            do {
                let data = try await Task.detached(priority: .userInitiated) {
                    try Data(contentsOf: url, options: .mappedIfSafe)
                }.value
                createPost(imageData: data, caption: "")
            } catch {
                // Silently skip unreadable files; consider surfacing an error toast in the future
            }
        }
    }

    // MARK: - Persistence
    private func setupPersistence() {
        Publishers.CombineLatest($me, $posts)
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .sink { [weak self] me, posts in
                try? self?.saveToDisk(me: me, posts: posts)
            }
            .store(in: &cancellables)
    }

    private static func storeURL() -> URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let folder = dir.appendingPathComponent("Swift-O-Gram", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("state.json")
    }

    private func saveToDisk(me: User, posts: [Post]) throws {
        let snap = AppStateSnapshot(me: me, posts: posts, stories: stories)
        let data = try JSONEncoder().encode(snap)
        try data.write(to: Self.storeURL(), options: .atomic)
    }

    private static func loadFromDisk() throws -> AppState {
        let url = storeURL()
        let data = try Data(contentsOf: url)
        let snap = try JSONDecoder().decode(AppStateSnapshot.self, from: data)
        let app = AppState(me: snap.me, posts: snap.posts)
        app.stories = snap.stories
        return app
    }
}
