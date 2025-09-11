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
    @State private var currentIndex = 0
    @State private var progress: CGFloat = 0
    @State private var timer: Timer?
    
    // Get all stories for this user
    private var userStories: [Story] {
        app.stories.filter { 
            $0.author.id == user.id && !$0.isExpired 
        }.sorted { $0.createdAt < $1.createdAt }
    }
    
    var body: some View {
        ZStack {
            if !userStories.isEmpty && currentIndex < userStories.count {
                let story = userStories[currentIndex]
                
                // Background with story image or placeholder
                Group {
                    if let imageData = story.imageData,
                       let image = PlatformImage(data: imageData) {
                        #if os(macOS)
                        Image(nsImage: image)
                            .resizable()
                            .scaledToFill()
                        #else
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                        #endif
                    } else {
                        // Use gradient placeholder
                        let h1 = Double((story.placeholderSeed % 100)) / 100.0
                        let h2 = Double(((story.placeholderSeed * 31) % 100)) / 100.0
                        Rectangle()
                            .fill(LinearGradient(colors: [
                                Color(hue: h1, saturation: 0.7, brightness: 0.9),
                                Color(hue: h2, saturation: 0.7, brightness: 0.7)
                            ], startPoint: .topLeading, endPoint: .bottomTrailing))
                    }
                }
                .ignoresSafeArea()
                
                // Overlay content
                VStack {
                    // Progress bars
                    HStack(spacing: 4) {
                        ForEach(0..<userStories.count, id: \.self) { index in
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.white.opacity(0.7))
                                .frame(height: 4)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(Color.white)
                                        .frame(width: index < currentIndex ? .infinity : (index == currentIndex ? progress * 200 : 0), height: 4)
                                        .animation(.linear(duration: 0.1), value: progress)
                                )
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 20)
                    
                    Spacer()
                    
                    // User info and caption
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            AvatarView(user: story.author, size: 40)
                            VStack(alignment: .leading) {
                                Text(story.author.username)
                                    .font(.headline)
                                    .foregroundColor(.white)
                                Text("\(story.createdAt, style: .relative)")
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.8))
                            }
                            Spacer()
                            Button(action: {
                                isPresented = false
                            }) {
                                Image(systemName: "xmark")
                                    .foregroundColor(.white)
                                    .font(.title2)
                            }
                        }
                        
                        if let caption = story.caption, !caption.isEmpty {
                            Text(caption)
                                .font(.body)
                                .foregroundColor(.white)
                                .padding(.horizontal)
                                .padding(.vertical, 8)
                                .background(Color.black.opacity(0.5))
                                .cornerRadius(8)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 40)
                }
            } else {
                // No stories or invalid index
                VStack {
                    Text("No stories available")
                        .font(.headline)
                    
                    Button("Close") {
                        isPresented = false
                    }
                }
            }
        }
        .onAppear {
            startTimer()
            // Mark current story as viewed
            if !userStories.isEmpty && currentIndex < userStories.count {
                var story = userStories[currentIndex]
                story.markAsViewed(by: app.me.id)
                // Update the story in app state
                if let index = app.stories.firstIndex(where: { $0.id == story.id }) {
                    app.stories[index] = story
                }
            }
        }
        .onDisappear {
            stopTimer()
        }
        .onTapGesture { location in
            let screenWidth = NSScreen.main?.frame.width ?? 300
            if location.x < screenWidth / 2 {
                // Tap on left side - go to previous story
                goToPreviousStory()
            } else {
                // Tap on right side - go to next story
                goToNextStory()
            }
        }
        .gesture(
            DragGesture()
                .onEnded { value in
                    if value.translation.width < -50 {
                        // Swipe left - go to next story
                        goToNextStory()
                    } else if value.translation.width > 50 {
                        // Swipe right - go to previous story
                        goToPreviousStory()
                    }
                }
        )
    }
    
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            progress += 0.05
            if progress >= 1.0 {
                goToNextStory()
            }
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    private func goToNextStory() {
        stopTimer()
        progress = 0
        
        if currentIndex < userStories.count - 1 {
            currentIndex += 1
            // Mark new story as viewed
            var story = userStories[currentIndex]
            story.markAsViewed(by: app.me.id)
            if let index = app.stories.firstIndex(where: { $0.id == story.id }) {
                app.stories[index] = story
            }
            startTimer()
        } else {
            // No more stories, dismiss viewer
            isPresented = false
        }
    }
    
    private func goToPreviousStory() {
        stopTimer()
        progress = 0
        
        if currentIndex > 0 {
            currentIndex -= 1
            startTimer()
        } else {
            // Already at first story
            progress = 0
        }
    }
}

#if DEBUG
struct StoryViewerView_Previews: PreviewProvider {
    static var previews: some View {
        StoryViewerView(
            isPresented: .constant(true),
            user: User.sample("user", hue: 0.5)
        )
        .environmentObject(AppState.bootstrap())
    }
}
#endif