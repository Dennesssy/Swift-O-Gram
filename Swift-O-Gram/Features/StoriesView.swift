//
//  StoriesView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI

struct StoriesView: View {
    @EnvironmentObject var app: AppState
    @State private var selectedStory: Story?
    @State private var currentIndex: Int = 0
    @State private var progress: CGFloat = 0
    @State private var timer: Timer?
    
    var body: some View {
        if let story = selectedStory {
            GeometryReader { geometry in
                ZStack {
                    // Story image
                    if let imageData = story.imageData, let image = PlatformImage(data: imageData) {
                        #if os(macOS)
                        Image(nsImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .clipped()
                        #else
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .clipped()
                        #endif
                    } else {
                        GradientPlaceholder(seed: story.placeholderSeed)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                    }
                    
                    // Progress indicators
                    VStack {
                        HStack(spacing: 4) {
                            ForEach(app.stories.indices, id: \.self) { index in
                                Capsule()
                                    .fill(index == currentIndex ? Color.white : Color.gray)
                                    .frame(height: 4)
                                    .overlay(
                                        Capsule()
                                            .fill(Color.white)
                                            .frame(width: index == currentIndex ? geometry.size.width / CGFloat(app.stories.count) * progress : 0, height: 4)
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
                            AvatarView(user: story.author, size: 40)
                            VStack(alignment: .leading) {
                                Text(story.author.username)
                                    .foregroundColor(.white)
                                    .bold()
                                if let caption = story.caption {
                                    Text(caption)
                                        .foregroundColor(.white)
                                        .font(.caption)
                                }
                            }
                            Spacer()
                            Text(timeAgo(from: story.createdAt))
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
            // Stories strip view
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    // Add story button
                    Button(action: {
                        // Add story action
                    }) {
                        VStack {
                            ZStack {
                                Circle()
                                    .fill(Color.gray.opacity(0.2))
                                    .frame(width: 60, height: 60)
                                
                                Image(systemName: "plus")
                                    .foregroundColor(.white)
                                    .font(.title2)
                            }
                            Text("Your story")
                                .font(.caption)
                                .foregroundColor(.primary)
                                .lineLimit(1)
                        }
                    }
                    
                    // User stories
                    ForEach(app.stories) { story in
                        Button(action: {
                            selectedStory = story
                            currentIndex = app.stories.firstIndex(of: story) ?? 0
                            progress = 0
                        }) {
                            VStack {
                                ZStack {
                                    Circle()
                                        .fill(Color.gray.opacity(0.2))
                                        .frame(width: 60, height: 60)
                                    
                                    Circle()
                                        .stroke(
                                            LinearGradient(
                                                gradient: Gradient(colors: [.red, .orange, .yellow, .green, .blue, .purple]),
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            lineWidth: 3
                                        )
                                        .frame(width: 60, height: 60)
                                    
                                    if let imageData = story.imageData, let image = PlatformImage(data: imageData) {
                                        #if os(macOS)
                                        Image(nsImage: image)
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                            .frame(width: 54, height: 54)
                                            .clipShape(Circle())
                                        #else
                                        Image(uiImage: image)
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                            .frame(width: 54, height: 54)
                                            .clipShape(Circle())
                                        #endif
                                    } else {
                                        GradientPlaceholder(seed: story.placeholderSeed)
                                            .frame(width: 54, height: 54)
                                            .clipShape(Circle())
                                    }
                                }
                                Text(story.author.username)
                                    .font(.caption)
                                    .foregroundColor(.primary)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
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
        
        if currentIndex < app.stories.count - 1 {
            currentIndex += 1
            selectedStory = app.stories[currentIndex]
            startTimer()
        } else {
            // End of stories
            selectedStory = nil
        }
    }
    
    private func moveToPreviousStory() {
        stopTimer()
        progress = 0
        
        if currentIndex > 0 {
            currentIndex -= 1
            selectedStory = app.stories[currentIndex]
            startTimer()
        } else {
            // Beginning of stories
            selectedStory = nil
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
    StoriesView()
        .environmentObject(AppState.bootstrap())
}
