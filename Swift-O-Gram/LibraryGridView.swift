//
//  LibraryGridView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI

struct LibraryGridView: View {
    @EnvironmentObject var app: AppState
    @Binding var itemSize: CGFloat
    @Binding var selectedPostID: UUID?

    private var filtered: [Post] {
        let ids = app.filteredPostIDs
        let posts = app.posts.filter { ids.contains($0.id) }
        return posts.filter { p in
            switch app.libraryFilter {
            case .favorites?: return p.isLikedByMe
            case .myPosts?: return p.author.id == app.me.id
            case .messages?: return false
            default: return true
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                // Start with Stories strip
                StoriesStripView(selectedPostID: $selectedPostID, showingStoryCreation: .constant(false), showingStoryViewer: .constant(false), selectedStoryUser: .constant(nil))
                    .padding(.vertical, 8)

                // Horizontal carousel for recent posts
                HorizontalCarousel(posts: filtered, itemSize: itemSize, selectedPostID: $selectedPostID)

                // Fallback grid for density
                let dynamicCount = max(1, Int(ceil(UIScreenScaleWidth() / itemSize)))
                let count = min(5, dynamicCount)
                let columns = Array(repeating: GridItem(.adaptive(minimum: itemSize, maximum: itemSize)), count: count)
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(filtered) { post in
                        ZStack {
                            PostImageView(post: post)
                                .frame(width: itemSize, height: itemSize)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(selectedPostID == post.id ? Color.accentColor : Color.clear, lineWidth: 3)
                                )
                            VStack {
                                Spacer()
                                HStack(spacing: 10) {
                                    Label("\(post.likeCount)", systemImage: "heart.fill")
                                        .font(.caption2)
                                        .padding(.horizontal, 6).padding(.vertical, 3)
                                        .background(.ultraThinMaterial)
                                        .clipShape(Capsule())
                                    if !post.comments.isEmpty {
                                        Label("\(post.comments.count)", systemImage: "text.bubble.fill")
                                            .font(.caption2)
                                            .padding(.horizontal, 6).padding(.vertical, 3)
                                            .background(.ultraThinMaterial)
                                            .clipShape(Capsule())
                                    }
                                    Spacer()
                                }
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { selectedPostID = post.id }
                    }
                }
                .padding(12)
            }
        }
        .background(Color.platformBackground)
    }

    private func UIScreenScaleWidth() -> CGFloat {
        #if os(macOS)
        return NSScreen.main?.visibleFrame.width ?? 1200
        #else
        return UIScreen.main.bounds.width
        #endif
    }
}

#Preview {
    LibraryGridView(itemSize: .constant(120), selectedPostID: .constant(nil))
        .environmentObject(AppState.bootstrap())
}
