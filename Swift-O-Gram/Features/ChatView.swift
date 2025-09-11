//
//  ChatView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 8/23/25.
//

import SwiftUI
import PhotosUI

struct ChatView: View {
    @EnvironmentObject var app: AppState
    @State private var newMessage = ""
    @State private var messages: [Message] = []
    @State private var isAttachmentPickerPresented = false
    @State private var selectedAttachment: PhotosPickerItem?
    @State private var attachmentImageData: Data?
    @State private var isShareSheetPresented = false
    @FocusState private var isTextFieldFocused: Bool
    
    let conversation: Conversation
    
    var body: some View {
        VStack {
            // Chat header
            ChatHeaderView(
                conversation: conversation,
                onShareTap: { isShareSheetPresented = true }
            )
            
            // Messages list
            ScrollViewReader { scrollView in
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(messages) { message in
                            ChatMessageView(message: message, currentUser: app.me)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                }
                .onTapGesture {
                    isTextFieldFocused = false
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
            MessageInputView(
                newMessage: $newMessage,
                isAttachmentPickerPresented: $isAttachmentPickerPresented,
                selectedAttachment: $selectedAttachment,
                attachmentImageData: $attachmentImageData,
                isTextFieldFocused: $isTextFieldFocused,
                onSend: sendMessage,
                onShareTap: { isShareSheetPresented = true }
            )
        }
        .sheet(isPresented: $isShareSheetPresented) {
            ShareView(isPresented: $isShareSheetPresented) { post, story in
                if let post = post {
                    sharePost(post)
                } else if let story = story {
                    shareStory(story)
                }
            }
        }
        .onAppear {
            // Load messages for this conversation
            messages = conversation.messages.sorted { $0.timestamp < $1.timestamp }
        }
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
    
    private func sendMessage() {
        guard !newMessage.isEmpty || attachmentImageData != nil else { return }
        
        let messageType: MessageType = attachmentImageData != nil ? .image : .text
        let message = Message(
            sender: app.me,
            content: newMessage,
            mediaData: attachmentImageData,
            messageType: messageType
        )
        
        messages.append(message)
        newMessage = ""
        attachmentImageData = nil
        selectedAttachment = nil
    }
    
    private func sharePost(_ post: Post) {
        // Create a message representing the shared post
        let message = Message(
            sender: app.me,
            content: post.caption,
            messageType: .post,
            sharedPostId: post.id
        )
        
        messages.append(message)
    }
    
    private func shareStory(_ story: Story) {
        // Create a message representing the shared story
        let message = Message(
            sender: app.me,
            content: story.caption ?? "Shared a story",
            messageType: .story,
            sharedStoryId: story.id
        )
        
        messages.append(message)
    }
}

struct ChatHeaderView: View {
    @EnvironmentObject var app: AppState
    let conversation: Conversation
    var onShareTap: () -> Void
    
    var body: some View {
        HStack {
            Button(action: {}) {
                Image(systemName: "chevron.left")
            }
            
            VStack {
                Text(conversation.title(for: app.me.id))
                    .font(.headline)
                
                Text("Online") // This would be dynamic in a real app
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button(action: onShareTap) {
                Image(systemName: "square.and.arrow.up")
            }
            
            Button(action: {}) {
                Image(systemName: "video")
            }
            
            Button(action: {}) {
                Image(systemName: "phone")
            }
            
            Button(action: {}) {
                Image(systemName: "ellipsis")
            }
        }
        .padding()
#if os(macOS)
        .background(Color.platformBackground)
#else
        .background(Color(.systemBackground))
#endif
        .overlay(
            Rectangle()
                .frame(height: 0.5)
                #if os(macOS)
                .foregroundColor(Color(nsColor: .separatorColor))
                #else
                .foregroundColor(Color(.separator))
                #endif
            , alignment: .bottom
        )
    }
}

struct MessageInputView: View {
    @Binding var newMessage: String
    @Binding var isAttachmentPickerPresented: Bool
    @Binding var selectedAttachment: PhotosPickerItem?
    @Binding var attachmentImageData: Data?
    @FocusState.Binding var isTextFieldFocused: Bool
    var onSend: () -> Void
    var onShareTap: () -> Void
    
    var body: some View {
        HStack {
            // Attachment button
            Button(action: { isAttachmentPickerPresented = true }) {
                Image(systemName: "plus")
                    .font(.title3)
            }
            .padding(.leading, 8)
            
            // Share button
            Button(action: onShareTap) {
                Image(systemName: "square.and.arrow.up")
                    .font(.title3)
            }
            
            // Text field
            TextField("Message", text: $newMessage, axis: .vertical)
                .textFieldStyle(.plain)
                .focused($isTextFieldFocused)
                .padding(.vertical, 8)
            
            // Send button
            Button(action: onSend) {
                Image(systemName: "paperplane.fill")
                    .font(.title3)
            }
            .padding(.trailing, 8)
            .disabled(newMessage.isEmpty && attachmentImageData == nil)
        }
        .photosPicker(isPresented: $isAttachmentPickerPresented, selection: $selectedAttachment)
        #if os(macOS)
        .background(RoundedRectangle(cornerRadius: 20).fill(Color.platformBackground))
        #else
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(.systemBackground)))
        #endif
        .padding(.horizontal)
        .padding(.bottom, 8)
        .shadow(radius: 1)
    }
}

#if DEBUG
struct ChatView_Previews: PreviewProvider {
    static var previews: some View {
        ChatView(conversation: Conversation(participants: [], messages: []))
            .environmentObject(AppState.bootstrap())
    }
}
#endif
