//
//  PostDetailView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI

struct PostDetailView: View {
    let post: Post
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Post header
                HStack {
                    AvatarView(user: post.author, size: 40)
                    VStack(alignment: .leading) {
                        Text(post.author.username)
                            .font(.headline)
                        Text(post.createdAt, style: .date)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding(.horizontal)
                
                // Post image
                PostImageView(post: post)
                    .frame(maxWidth: .infinity)
                    .aspectRatio(1, contentMode: .fit)
                
                // Post actions
                HStack(spacing: 16) {
                    Button(action: {}) {
                        Image(systemName: post.isLikedByMe ? "heart.fill" : "heart")
                            .foregroundColor(post.isLikedByMe ? .red : .primary)
                            .font(.title2)
                    }
                    
                    Button(action: {}) {
                        Image(systemName: "bubble.right")
                            .font(.title2)
                    }
                    
                    Button(action: {}) {
                        Image(systemName: "paperplane")
                            .font(.title2)
                    }
                    
                    Spacer()
                    
                    Button(action: {}) {
                        Image(systemName: "bookmark")
                            .font(.title2)
                    }
                }
                .padding(.horizontal)
                
                // Like count
                Text("\(post.likeCount) likes")
                    .font(.headline)
                    .padding(.horizontal)
                
                // Caption
                if !post.caption.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .top) {
                            Text(post.author.username)
                                .font(.headline)
                            Text(post.caption)
                        }
                        .padding(.horizontal)
                        
                        // Hashtags and mentions
                        let parsed = HashtagMentionParser.parse(post.caption)
                        if !parsed.hashtags.isEmpty || !parsed.mentions.isEmpty {
                            HStack(spacing: 6) {
                                ForEach(parsed.hashtags, id: \.self) { tag in
                                    Text("#\(tag)")
                                        .font(.caption2)
                                        .padding(.horizontal, 6).padding(.vertical, 3)
                                        .background(Color.gray.opacity(0.15))
                                        .clipShape(Capsule())
                                }
                                ForEach(parsed.mentions, id: \.self) { m in
                                    Text("@\(m)")
                                        .font(.caption2)
                                        .padding(.horizontal, 6).padding(.vertical, 3)
                                        .background(Color.blue.opacity(0.15))
                                        .clipShape(Capsule())
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
                
                // Comments
                if !post.comments.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(post.comments) { comment in
                            HStack(alignment: .top) {
                                Text(comment.user.username)
                                    .font(.headline)
                                Text(comment.text)
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                
                // Timestamp
                Text(post.createdAt, style: .date)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal)
                
                Spacer()
            }
        }
        .navigationTitle("Post")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationView {
        PostDetailView(post: Post.makePlaceholder(author: User.sample("user", hue: 0.5), caption: "This is a sample post with #hashtag and @mention", seed: 123, likes: 42, liked: true))
    }
}