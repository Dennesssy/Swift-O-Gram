// !ai review
//
//  Models.swift
//  Swift-O-Gram
//
//  Created by GitHub Copilot on 8/20/25.
//

import Foundation
import SwiftUI

struct User: Identifiable, Hashable, Codable {
    let id: UUID
    var username: String
    var avatarHue: Double // 0...1, used to render a colored avatar

    static func sample(_ name: String, hue: Double) -> User {
        .init(id: UUID(), username: name, avatarHue: hue)
    }
}

struct Comment: Identifiable, Hashable, Codable {
    let id: UUID
    let user: User
    var text: String
    var createdAt: Date
}

struct Post: Identifiable, Hashable, Codable {
    let id: UUID
    let author: User
    var caption: String
    var createdAt: Date

    // Media
    var imageData: Data? // optional image data (from PhotosPicker)
    var placeholderSeed: Int // used to render a gradient placeholder when image is nil

    // Social
    var likeCount: Int
    var isLikedByMe: Bool
    var comments: [Comment]
}

extension Post {
    static func makePlaceholder(author: User, caption: String, seed: Int, likes: Int = 0, liked: Bool = false) -> Post {
        .init(
            id: UUID(),
            author: author,
            caption: caption,
            createdAt: Date().addingTimeInterval(Double(-seed * 3_600)),
            imageData: nil,
            placeholderSeed: seed,
            likeCount: likes,
            isLikedByMe: liked,
            comments: []
        )
    }
}

// MARK: - Instagram Stories Models

struct Story: Identifiable, Hashable, Codable {
    let id: UUID
    let author: User
    var caption: String?
    var createdAt: Date
    var expiresAt: Date // 24 hours from creation
    
    // Media
    var imageData: Data? // Story image/video data
    var placeholderSeed: Int // For gradient placeholder when imageData is nil
    
    // Story-specific properties
    var viewedBy: [UUID] // User IDs who have viewed this story
    var isHighlight: Bool // Whether this story is saved as a highlight
    var duration: TimeInterval // Display duration for video stories
    
    init(id: UUID = UUID(), author: User, caption: String? = nil, imageData: Data? = nil, placeholderSeed: Int = Int.random(in: 0...10000), isHighlight: Bool = false, duration: TimeInterval = 15.0) {
        self.id = id
        self.author = author
        self.caption = caption
        self.createdAt = Date()
        self.expiresAt = Date().addingTimeInterval(24 * 60 * 60) // 24 hours
        self.imageData = imageData
        self.placeholderSeed = placeholderSeed
        self.viewedBy = []
        self.isHighlight = isHighlight
        self.duration = duration
    }
    
    // Check if story has expired
    var isExpired: Bool {
        Date() > expiresAt && !isHighlight
    }
    
    // Check if current user has viewed this story
    func isViewedBy(_ userId: UUID) -> Bool {
        viewedBy.contains(userId)
    }
    
    // Mark story as viewed by a user
    mutating func markAsViewed(by userId: UUID) {
        if !viewedBy.contains(userId) {
            viewedBy.append(userId)
        }
    }
}

struct StoryHighlight: Identifiable, Hashable, Codable {
    let id: UUID
    var title: String
    var coverStory: Story // The story used as cover image
    var stories: [Story] // All stories in this highlight
    let createdAt: Date
    
    init(id: UUID = UUID(), title: String, coverStory: Story, stories: [Story] = []) {
        self.id = id
        self.title = title
        self.coverStory = coverStory
        self.stories = stories.isEmpty ? [coverStory] : stories
        self.createdAt = Date()
    }
    
    // Add a story to this highlight
    mutating func addStory(_ story: Story) {
        var highlightStory = story
        highlightStory.isHighlight = true
        if !stories.contains(where: { $0.id == story.id }) {
            stories.append(highlightStory)
        }
    }
    
    // Remove a story from this highlight
    mutating func removeStory(_ storyId: UUID) {
        stories.removeAll { $0.id == storyId }
        // Update cover if it was removed
        if coverStory.id == storyId, let firstStory = stories.first {
            coverStory = firstStory
        }
    }
}

// MARK: - Direct Messages Models

enum MessageType: String, Codable, CaseIterable {
    case text = "text"
    case image = "image"
    case video = "video"
    case story = "story" // Shared story
    case post = "post" // Shared post
    case like = "like" // Heart reaction
}

struct Message: Identifiable, Hashable, Codable {
    let id: UUID
    let sender: User
    var content: String // Text content or empty for media messages
    var mediaData: Data? // Image/video data for media messages
    let timestamp: Date
    var isRead: Bool
    var messageType: MessageType
    
    // References for shared content
    var sharedPostId: UUID? // For shared posts
    var sharedStoryId: UUID? // For shared stories
    
    init(id: UUID = UUID(), sender: User, content: String, mediaData: Data? = nil, messageType: MessageType = .text, sharedPostId: UUID? = nil, sharedStoryId: UUID? = nil) {
        self.id = id
        self.sender = sender
        self.content = content
        self.mediaData = mediaData
        self.timestamp = Date()
        self.isRead = false
        self.messageType = messageType
        self.sharedPostId = sharedPostId
        self.sharedStoryId = sharedStoryId
    }
    
    // Create a text message
    static func text(from sender: User, content: String) -> Message {
        Message(sender: sender, content: content, messageType: .text)
    }
    
    // Create an image message
    static func image(from sender: User, imageData: Data, caption: String = "") -> Message {
        Message(sender: sender, content: caption, mediaData: imageData, messageType: .image)
    }
    
    // Create a like message
    static func like(from sender: User) -> Message {
        Message(sender: sender, content: "❤️", messageType: .like)
    }
}

struct Conversation: Identifiable, Hashable, Codable {
    let id: UUID
    var participants: [User]
    var messages: [Message]
    var lastMessage: Message?
    var unreadCount: Int
    let createdAt: Date
    
    init(id: UUID = UUID(), participants: [User], messages: [Message] = []) {
        self.id = id
        self.participants = participants
        self.messages = messages
        self.lastMessage = messages.last
        self.unreadCount = 0
        self.createdAt = Date()
    }
    
    // Add a new message to the conversation
    mutating func addMessage(_ message: Message) {
        messages.append(message)
        lastMessage = message
        unreadCount += 1
    }
    
    // Mark all messages as read
    mutating func markAsRead() {
        unreadCount = 0
        for index in messages.indices {
            messages[index].isRead = true
        }
    }
    
    // Get the other participant (for one-on-one chats)
    func otherParticipant(excluding userId: UUID) -> User? {
        participants.first { $0.id != userId }
    }
    
    // Get conversation title
    func title(for currentUserId: UUID) -> String {
        if participants.count == 2 {
            return otherParticipant(excluding: currentUserId)?.username ?? "Chat"
        } else {
            return participants.map { $0.username }.joined(separator: ", ")
        }
    }
}

// MARK: - Live Streaming Models

enum LiveStreamStatus: String, Codable, CaseIterable {
    case scheduled = "scheduled"
    case live = "live"
    case ended = "ended"
    case cancelled = "cancelled"
}

struct LiveStream: Identifiable, Hashable, Codable {
    let id: UUID
    let broadcaster: User
    var title: String
    var description: String?
    var status: LiveStreamStatus
    let createdAt: Date
    var startedAt: Date?
    var endedAt: Date?
    
    // Stream metrics
    var viewerCount: Int
    var totalViews: Int
    var viewers: [User] // Current viewers
    var maxViewers: Int // Peak concurrent viewers
    
    // Stream settings
    var isPrivate: Bool // Whether stream is visible to followers only
    var allowComments: Bool
    var allowViewerRequests: Bool // Whether viewers can request to join
    
    init(id: UUID = UUID(), broadcaster: User, title: String, description: String? = nil, isPrivate: Bool = false) {
        self.id = id
        self.broadcaster = broadcaster
        self.title = title
        self.description = description
        self.status = .scheduled
        self.createdAt = Date()
        self.startedAt = nil
        self.endedAt = nil
        self.viewerCount = 0
        self.totalViews = 0
        self.viewers = []
        self.maxViewers = 0
        self.isPrivate = isPrivate
        self.allowComments = true
        self.allowViewerRequests = false
    }
    
    // Start the live stream
    mutating func start() {
        status = .live
        startedAt = Date()
    }
    
    // End the live stream
    mutating func end() {
        status = .ended
        endedAt = Date()
        viewers.removeAll()
        viewerCount = 0
    }
    
    // Add a viewer to the stream
    mutating func addViewer(_ user: User) {
        if !viewers.contains(where: { $0.id == user.id }) {
            viewers.append(user)
            viewerCount = viewers.count
            totalViews += 1
            maxViewers = max(maxViewers, viewerCount)
        }
    }
    
    // Remove a viewer from the stream
    mutating func removeViewer(_ userId: UUID) {
        viewers.removeAll { $0.id == userId }
        viewerCount = viewers.count
    }
    
    // Get stream duration
    var duration: TimeInterval? {
        guard let start = startedAt else { return nil }
        let end = endedAt ?? Date()
        return end.timeIntervalSince(start)
    }
}

struct LiveStreamComment: Identifiable, Hashable, Codable {
    let id: UUID
    let streamId: UUID
    let user: User
    var text: String
    let timestamp: Date
    
    init(streamId: UUID, user: User, text: String) {
        self.id = UUID()
        self.streamId = streamId
        self.user = user
        self.text = text
        self.timestamp = Date()
    }
}

// MARK: - Notification Models

enum NotificationType: String, Codable, CaseIterable {
    case like = "like"
    case comment = "comment"
    case follow = "follow"
    case mention = "mention"
    case storyView = "story_view"
    case message = "message"
    case liveStream = "live_stream"
}

struct AppNotification: Identifiable, Hashable, Codable {
    let id: UUID
    let type: NotificationType
    let fromUser: User
    var title: String
    var body: String
    let timestamp: Date
    var isRead: Bool
    
    // References
    var postId: UUID?
    var storyId: UUID?
    var conversationId: UUID?
    var liveStreamId: UUID?
    
    init(type: NotificationType, fromUser: User, title: String, body: String, postId: UUID? = nil, storyId: UUID? = nil, conversationId: UUID? = nil, liveStreamId: UUID? = nil) {
        self.id = UUID()
        self.type = type
        self.fromUser = fromUser
        self.title = title
        self.body = body
        self.timestamp = Date()
        self.isRead = false
        self.postId = postId
        self.storyId = storyId
        self.conversationId = conversationId
        self.liveStreamId = liveStreamId
    }
    
    // Create a like notification
    static func like(fromUser: User, postId: UUID) -> AppNotification {
        AppNotification(
            type: .like,
            fromUser: fromUser,
            title: "New Like",
            body: "\(fromUser.username) liked your post",
            postId: postId
        )
    }
    
    // Create a comment notification
    static func comment(fromUser: User, postId: UUID, commentText: String) -> AppNotification {
        AppNotification(
            type: .comment,
            fromUser: fromUser,
            title: "New Comment",
            body: "\(fromUser.username): \(commentText)",
            postId: postId
        )
    }
    
    // Create a story view notification
    static func storyView(fromUser: User, storyId: UUID) -> AppNotification {
        AppNotification(
            type: .storyView,
            fromUser: fromUser,
            title: "Story View",
            body: "\(fromUser.username) viewed your story",
            storyId: storyId
        )
    }
    
    // Create a message notification
    static func message(fromUser: User, conversationId: UUID, messagePreview: String) -> AppNotification {
        AppNotification(
            type: .message,
            fromUser: fromUser,
            title: "New Message",
            body: "\(fromUser.username): \(messagePreview)",
            conversationId: conversationId
        )
    }
}
