//
//  DirectMessagesView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI
import PhotosUI

struct DirectMessagesView: View {
    @EnvironmentObject var app: AppState
    @State private var conversations: [Conversation] = []
    @State private var selectedConversation: Conversation?
    @State private var newMessageText = ""
    @State private var searchText = ""
    
    var body: some View {
        NavigationView {
            // Conversation list
            VStack {
                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    
                    TextField("Search", text: $searchText)
                }
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color(.gray).opacity(0.2)))
                .padding(.horizontal)
                
                // New message button
                HStack {
                    Spacer()
                    Button(action: {
                        // New message action
                    }) {
                        Image(systemName: "square.and.pencil")
                            .font(.title2)
                    }
                    .padding(.trailing)
                }
                
                // Conversation list
                ScrollView {
                    LazyVStack(spacing: 1) {
                        ForEach(filteredConversations) { conversation in
                            ConversationRowView(conversation: conversation) {
                                selectedConversation = conversation
                            }
                            .padding(.horizontal)
                        }
                    }
                }
            }
            .navigationTitle("Messages")
            
            // Conversation detail
            if let conversation = selectedConversation {
                ConversationView(conversation: conversation, 
                               messages: conversation.messages,
                               newMessageText: $newMessageText)
            } else {
                // Empty state
                VStack(spacing: 16) {
                    Image(systemName: "message")
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                    
                    Text("No conversation selected")
                        .font(.headline)
                    
                    Text("Select a conversation or start a new one")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear {
            loadConversations()
        }
    }
    
    private var filteredConversations: [Conversation] {
        if searchText.isEmpty {
            return conversations
        } else {
            return conversations.filter { conversation in
                conversation.participants.contains { user in
                    user.username.localizedCaseInsensitiveContains(searchText)
                }
            }
        }
    }
    
    private func loadConversations() {
        // In a real app, this would load from a database or API
        // For now, we'll create some sample conversations
        conversations = createSampleConversations()
    }
    
    private func createSampleConversations() -> [Conversation] {
        var conversations: [Conversation] = []
        
        // Create sample conversations
        let users = [
            User.sample("Alex", hue: 0.1),
            User.sample("Sam", hue: 0.3),
            User.sample("Jordan", hue: 0.5),
            User.sample("Taylor", hue: 0.7)
        ]
        
        for (index, user) in users.enumerated() {
            let sampleMessages: [Message] = [
                Message.text(from: user, content: "Hey there!"),
                Message.text(from: app.me, content: "Hello! How are you?"),
                Message.like(from: user),
                Message.text(from: user, content: "Check out this photo!")
            ]
            
            let conversation = Conversation(
                participants: [app.me, user],
                messages: sampleMessages
            )
            
            conversations.append(conversation)
        }
        
        return conversations
    }
}

struct ConversationRowView: View {
    @EnvironmentObject var app: AppState
    let conversation: Conversation
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                // User avatar
                if let otherUser = conversation.otherParticipant(excluding: app.me.id) {
                    AvatarView(user: otherUser, size: 50)
                } else {
                    Circle()
                        .fill(Color.blue)
                        .frame(width: 50, height: 50)
                }
                
                VStack(alignment: .leading) {
                    // User name
                    if let otherUser = conversation.otherParticipant(excluding: app.me.id) {
                        Text(otherUser.username)
                            .font(.headline)
                    } else {
                        Text("Group Chat")
                            .font(.headline)
                    }
                    
                    // Last message preview
                    if let lastMessage = conversation.lastMessage {
                        switch lastMessage.messageType {
                        case .text:
                            Text(lastMessage.content)
                                .lineLimit(2)
                                .foregroundColor(.secondary)
                        case .like:
                            Text("❤️ Liked a message")
                                .foregroundColor(.secondary)
                        case .image:
                            Text("📷 Sent a photo")
                                .foregroundColor(.secondary)
                        default:
                            Text(lastMessage.content)
                                .lineLimit(2)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Spacer()
                
                // Timestamp and unread count
                VStack {
                    if let lastMessage = conversation.lastMessage {
                        Text(formatTimestamp(lastMessage.timestamp))
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                    
                    if conversation.unreadCount > 0 {
                        Text("\(conversation.unreadCount)")
                            .font(.caption)
                            .foregroundColor(.white)
                            .padding(6)
                            .background(Color.blue)
                            .clipShape(Circle())
                    }
                }
            }
            .padding(.vertical, 8)
        }
    }
    
    private func formatTimestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        if Calendar.current.isDateInToday(date) {
            formatter.timeStyle = .short
        } else {
            formatter.dateStyle = .short
        }
        return formatter.string(from: date)
    }
}

struct ConversationView: View {
    @EnvironmentObject var app: AppState
    let conversation: Conversation
    let messages: [Message]
    @Binding var newMessageText: String
    @State private var selectedAttachment: PhotosPickerItem?
    @State private var attachmentImageData: Data?
    @State private var isAttachmentPickerPresented = false
    
    var body: some View {
        VStack {
            // Message list
            ScrollViewReader { scrollView in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(messages) { message in
                            ChatMessageView(message: message, currentUser: app.me)
                        }
                    }
                    .padding()
                }
                .onTapGesture {
                    // Dismiss keyboard when tapping outside
                }
            }
            
            // Attachment preview
            if let imageData = attachmentImageData,
               let image = PlatformImage(data: imageData) {
                HStack {
                    Spacer()
                    #if os(macOS)
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(height: 100)
                    #else
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(height: 100)
                    #endif
                    Spacer()
                }
                .padding(.horizontal)
            }
            
            // Message input area
            HStack {
                // Attachment button
                Button(action: { isAttachmentPickerPresented = true }) {
                    Image(systemName: "plus")
                        .font(.title3)
                }
                .padding(.leading, 8)
                
                // Text field
                TextField("Message", text: $newMessageText, axis: .vertical)
                    .textFieldStyle(.plain)
                    .padding(.vertical, 8)
                
                // Send button
                Button(action: {
                    // Send message action
                }) {
                    Image(systemName: "paperplane.fill")
                        .font(.title3)
                }
                .padding(.trailing, 8)
                .disabled(newMessageText.isEmpty && attachmentImageData == nil)
            }
            .background(RoundedRectangle(cornerRadius: 20).fill(Color.platformBackground))
            .padding(.horizontal)
            .padding(.bottom, 8)
            .shadow(radius: 1)
        }
        .navigationTitle(conversationTitle)
        .photosPicker(isPresented: $isAttachmentPickerPresented, selection: $selectedAttachment)
        .onChange(of: selectedAttachment) { _, newItem in
            Task {
                if let newItem = newItem {
                    if let data = try? await newItem.loadTransferable(type: Data.self) {
                        attachmentImageData = data
                    }
                }
            }
        }
    }
    
    private var conversationTitle: String {
        if conversation.participants.count == 2 {
            if let otherUser = conversation.otherParticipant(excluding: app.me.id) {
                return otherUser.username
            }
        } else if conversation.participants.count > 2 {
            return "Group Chat"
        }
        return "Chat"
    }
}

// MessageView removed in favor of existing ChatMessageView for consistency

#Preview {
    DirectMessagesView()
        .environmentObject(AppState.bootstrap())
}
