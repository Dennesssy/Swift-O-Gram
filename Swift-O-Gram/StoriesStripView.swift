//
//  StoriesStripView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI

struct StoriesStripView: View {
    @EnvironmentObject var app: AppState
    @Binding var selectedPostID: UUID?
    @Binding var showingStoryCreation: Bool
    @Binding var showingStoryViewer: Bool
    @Binding var selectedStoryUser: User?

    // Get unique authors who have stories
    private var storyAuthors: [User] {
        var seen = Set<UUID>()
        var authors: [User] = []
        
        // First add authors who have stories
        for story in app.stories {
            if !seen.contains(story.author.id) {
                seen.insert(story.author.id)
                authors.append(story.author)
            }
        }
        
        // Then add authors from posts who don't have stories
        for p in app.posts {
            if !seen.contains(p.author.id) {
                seen.insert(p.author.id)
                authors.append(p.author)
            }
        }
        
        return authors
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                // "Your Story" button
                VStack(spacing: 6) {
                    Button(action: { 
                        showingStoryCreation = true
                    }) {
                        AvatarView(user: app.me, size: 44)
                            .overlay(
                                Circle().stroke(Color.blue, lineWidth: 2)
                            )
                            .overlay(
                                Image(systemName: "plus")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(.white)
                                    .background(Circle().fill(Color.blue).frame(width: 20, height: 20))
                                    .offset(x: 15, y: 15)
                                , alignment: .bottomTrailing
                            )
                    }
                    Text("Your Story").font(.caption2).lineLimit(1)
                        .frame(width: 60)
                }
                
                ForEach(storyAuthors, id: \.id) { user in
                    VStack(spacing: 6) {
                        Button(action: { 
                            // Check if user has stories
                            let userStories = app.stories.filter { $0.author.id == user.id && !$0.isExpired }
                            if !userStories.isEmpty {
                                // Show story viewer
                                selectedStoryUser = user
                                showingStoryViewer = true
                            } else {
                                selectLatestPost(for: user)
                            }
                        }) {
                            AvatarView(user: user, size: 44)
                                .overlay(
                                    Circle().stroke(
                                        LinearGradient(gradient: Gradient(colors: userStories(for: user).isEmpty ? [Color.gray, Color.gray] : [Color.pink, Color.orange]), startPoint: .topLeading, endPoint: .bottomTrailing), 
                                        lineWidth: 2
                                    )
                                )
                        }
                        Text(user.username).font(.caption2).lineLimit(1)
                            .frame(width: 60)
                    }
                }
            }
            .padding(.horizontal, 8)
        }
    }

    private func selectLatestPost(for user: User) {
        if let post = app.posts.filter({ $0.author.id == user.id }).sorted(by: { $0.createdAt > $1.createdAt }).first {
            selectedPostID = post.id
        }
    }
    
    // Get stories for a specific user
    private func userStories(for user: User) -> [Story] {
        return app.stories.filter { $0.author.id == user.id && !$0.isExpired }
    }
}

#Preview {
    StoriesStripView(selectedPostID: .constant(nil), showingStoryCreation: .constant(false), showingStoryViewer: .constant(false), selectedStoryUser: .constant(nil))
        .environmentObject(AppState.bootstrap())
}