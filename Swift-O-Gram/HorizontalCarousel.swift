//
//  HorizontalCarousel.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI

struct HorizontalCarousel: View {
    let posts: [Post]
    var itemSize: CGFloat
    @Binding var selectedPostID: UUID?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(posts) { post in
                    PostImageView(post: post)
                        .frame(width: itemSize * 1.6, height: itemSize * 1.6)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(selectedPostID == post.id ? Color.accentColor : Color.clear, lineWidth: 3)
                        )
                        .onTapGesture { selectedPostID = post.id }
                }
            }
            .padding(.horizontal, 12)
        }
        .frame(height: itemSize * 1.8)
    }
}

#Preview {
    HorizontalCarousel(posts: [
        Post.makePlaceholder(author: User.sample("user1", hue: 0.1), caption: "Post 1", seed: 1),
        Post.makePlaceholder(author: User.sample("user2", hue: 0.2), caption: "Post 2", seed: 2),
        Post.makePlaceholder(author: User.sample("user3", hue: 0.3), caption: "Post 3", seed: 3)
    ], itemSize: 120, selectedPostID: .constant(nil))
        .environmentObject(AppState.bootstrap())
}