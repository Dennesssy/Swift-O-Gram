//
//  StoryViewerView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI

struct StoryViewerView: View {
    @EnvironmentObject var app: AppState
    @Binding var isPresented: Bool
    let user: User
    @State private var currentIndex: Int = 0
    @State private var progress: CGFloat = 0
    @State private var timer: Timer?
    
    // Get stories for this user
    private var userStories: [Story] {
        app.stories.filter { $0.author.id == user.id && !$0.isExpired }
    }
    
    var body: some View {
        if !userStories.isEmpty {
            GeometryReader { geometry in
                ZStack {
                    // Story image
                    if let imageData = userStories[currentIndex].imageData, let image = NSImage(data: imageData) {
                        Image(nsImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .clipped()
                    } else {
                        GradientPlaceholder(seed: userStories[currentIndex].placeholderSeed)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                    }
                    
                    // Progress indicators
                    VStack {
                        HStack(spacing: 4) {
                            ForEach(userStories.indices, id: \.self) { index in
                                Capsule()
                                    .fill(index == currentIndex ? Color.white : Color.gray)
                                    .frame(height: 4)
                                    .overlay(
                                        Capsule()
                                            .fill(Color.white)
                                            .frame(width: index == currentIndex ? geometry.size.width / CGFloat(userStories.count) * progress : 0, height: 4)
                                            .clipped(),
                                        alignment: .leading
                                    )
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 20)
                        
                        Spacer()
                        
                        // Story info
                        HStack {
                            AvatarView(user: userStories[currentIndex].author, size: 40)
                            VStack(alignment: .leading) {
                                Text(userStories[currentIndex].author.username)
                                    .foregroundColor(.white)
                                    .bold()
                                if let caption = userStories[currentIndex].caption {
                                    Text(caption)
                                        .foregroundColor(.white)
                                        .font(.caption)
                                }
                            }
                            Spacer()
                            Text(timeAgo(from: userStories[currentIndex].createdAt))
                                .foregroundColor(.white)
                                .font(.caption)
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 20)
                    }
                }
                .onAppear {
                    startTimer()
                }
                .onDisappear {
                    stopTimer()
                }
                .onTapGesture { location in
                    // Move to next or previous story based on tap position
                    if location.x < geometry.size.width / 2 {
                        moveToPreviousStory()
                    } else {
                        moveToNextStory()
                    }
                }
                .gesture(
                    DragGesture()
                        .onEnded { value in
                            if value.translation.width < -50 {
                                moveToNextStory()
                            } else if value.translation.width > 50 {
                                moveToPreviousStory()
                            }
                        }
                )
            }
        } else {
            // No stories for this user
            VStack {
                Text("No stories available")
                    .font(.headline)
                
                Button("Close") {
                    isPresented = false
                }
                .padding()
            }
        }
    }
    
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            progress += 0.01
            if progress >= 1.0 {
                moveToNextStory()
            }
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    private func moveToNextStory() {
        stopTimer()
        progress = 0
        
        if currentIndex < userStories.count - 1 {
            currentIndex += 1
            startTimer()
        } else {
            // End of stories
            isPresented = false
        }
    }
    
    private func moveToPreviousStory() {
        stopTimer()
        progress = 0
        
        if currentIndex > 0 {
            currentIndex -= 1
            startTimer()
        } else {
            // Beginning of stories
            isPresented = false
        }
    }
    
    private func timeAgo(from date: Date) -> String {
        let interval = Date().timeIntervalSince(date)
        if interval < 60 {
            return "Just now"
        } else if interval < 3600 {
            return "\(Int(interval / 60))m ago"
        } else if interval < 86400 {
            return "\(Int(interval / 3600))h ago"
        } else {
            return "\(Int(interval / 86400))d ago"
        }
    }
}

#Preview {
    StoryViewerView(isPresented: .constant(true), user: User.sample("user", hue: 0.5))
        .environmentObject(AppState.bootstrap())
}