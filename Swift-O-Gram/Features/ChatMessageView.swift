//
//  ChatMessageView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 8/23/25.
//

import SwiftUI

struct ChatMessageView: View {
    @EnvironmentObject var app: AppState
    let message: Message
    let currentUser: User
    
    private var isFromCurrentUser: Bool {
        message.sender.id == currentUser.id
    }
    
    var body: some View {
        HStack {
            if isFromCurrentUser {
                Spacer()
            }
            
            VStack(alignment: isFromCurrentUser ? .trailing : .leading) {
                // Sender name (for group chats)
                if !isFromCurrentUser {
                    Text(message.sender.username)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                // Message content
                switch message.messageType {
                case .text:
                    Text(message.content)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(isFromCurrentUser ? Color.blue : Color.gray.opacity(0.2))
                        .foregroundColor(isFromCurrentUser ? .white : .primary)
                        .cornerRadius(18)
                    
                case .image:
                    if let imageData = message.mediaData,
                       let image = PlatformImage(data: imageData) {
                        #if os(macOS)
                        Image(nsImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxWidth: 250, maxHeight: 300)
                            .cornerRadius(18)
                        #else
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxWidth: 250, maxHeight: 300)
                            .cornerRadius(18)
                        #endif
                    } else {
                        Text("Image")
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(Color.gray.opacity(0.2))
                            .cornerRadius(18)
                    }
                    
                    if !message.content.isEmpty {
                        Text(message.content)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(isFromCurrentUser ? Color.blue : Color.gray.opacity(0.2))
                            .foregroundColor(isFromCurrentUser ? .white : .primary)
                            .cornerRadius(18)
                    }
                    
                case .like:
                    Text("❤️")
                        .font(.largeTitle)
                        .padding()
                        .background(Color.gray.opacity(0.2))
                        .cornerRadius(18)
                    
                case .post:
                    sharedPostView
                    
                case .story:
                    sharedStoryView
                    
                default:
                    Text(message.content)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(isFromCurrentUser ? Color.blue : Color.gray.opacity(0.2))
                        .foregroundColor(isFromCurrentUser ? .white : .primary)
                        .cornerRadius(18)
                }
                
                // Timestamp
                Text(formatTimestamp(message.timestamp))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            if !isFromCurrentUser {
                Spacer()
            }
        }
        .padding(isFromCurrentUser ? .leading : .trailing, 60)
    }
    
    private var sharedPostView: some View {
        HStack {
            if let postId = message.sharedPostId,
               let post = app.posts.first(where: { $0.id == postId }) {
                if let imageData = post.imageData,
                   let image = PlatformImage(data: imageData) {
                    #if os(macOS)
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 50, height: 50)
                        .clipped()
                        .cornerRadius(8)
                    #else
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 50, height: 50)
                        .clipped()
                        .cornerRadius(8)
                    #endif
                } else {
                    Color.gray.opacity(0.2)
                        .frame(width: 50, height: 50)
                        .cornerRadius(8)
                }
                
                VStack(alignment: .leading) {
                    Text("Shared a post")
                        .font(.headline)
                        .lineLimit(1)
                    
                    Text(post.caption)
                        .font(.subheadline)
                        .lineLimit(2)
                        .foregroundColor(.secondary)
                }
            } else {
                Text("Shared a post")
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color.gray.opacity(0.2))
                    .cornerRadius(18)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(18)
    }
    
    private var sharedStoryView: some View {
        HStack {
            ZStack {
                Circle()
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Circle()
                    .stroke(
                        LinearGradient(
                            gradient: Gradient(colors: [.red, .orange, .yellow, .green, .blue, .purple]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 3
                    )
                    .frame(width: 50, height: 50)
            }
            
            VStack(alignment: .leading) {
                Text("Shared a story")
                    .font(.headline)
                
                Text(message.content)
                    .font(.subheadline)
                    .lineLimit(2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(18)
    }
    
    private func formatTimestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

#if DEBUG
struct ChatMessageView_Previews: PreviewProvider {
    static var previews: some View {
        ChatMessageView(
            message: Message.text(from: User.sample("John", hue: 0.5), content: "Hello!"),
            currentUser: User.sample("Jane", hue: 0.3)
        )
        .environmentObject(AppState.bootstrap())
    }
}
#endif