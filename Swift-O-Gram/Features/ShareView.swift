//
//  ShareView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 8/23/25.
//

import SwiftUI

// MARK: - Platform-specific colors
#if os(macOS)
extension Color {
    static let systemGray6 = Color(NSColor.systemGray)
    static let systemGray5 = Color(NSColor.systemGray.withAlphaComponent(0.8))
}
#endif

struct ShareView: View {
    @EnvironmentObject var app: AppState
    @Binding var isPresented: Bool
    let onShare: (Post?, Story?) -> Void
    
    @State private var selectedTab = 0
    @State private var searchText = ""
    
    var body: some View {
        NavigationView {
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
                
                // Tab view for posts/stories
                Picker("Share", selection: $selectedTab) {
                    Text("Posts").tag(0)
                    Text("Stories").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                
                // Content based on selected tab
                if selectedTab == 0 {
                    postsGrid
                } else {
                    storiesGrid
                }
            }
            .navigationTitle("Share")
            .toolbar {
                ToolbarItem(placement: .navigation) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
            }
        }
    }
    
    private var postsGrid: some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 16) {
                ForEach(filteredPosts) { post in
                    Button(action: {
                        onShare(post, nil)
                        isPresented = false
                    }) {
                        if let imageData = post.imageData,
                           let image = PlatformImage(data: imageData) {
                            #if os(macOS)
                            Image(nsImage: image)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(height: 150)
                                .clipped()
                                .cornerRadius(8)
                            #else
                            Image(uiImage: image)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(height: 150)
                                .clipped()
                                .cornerRadius(8)
                            #endif
                        } else {
                            Color.gray.opacity(0.2)
                                .frame(height: 150)
                                .overlay(
                                    Text(post.caption)
                                        .font(.caption)
                                        .multilineTextAlignment(.center)
                                        .padding()
                                )
                                .cornerRadius(8)
                        }
                    }
                }
            }
            .padding()
        }
    }
    
    private var storiesGrid: some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 16) {
                ForEach(filteredStories) { story in
                    Button(action: {
                        onShare(nil, story)
                        isPresented = false
                    }) {
                        ZStack {
                            if let imageData = story.imageData,
                               let image = PlatformImage(data: imageData) {
                                #if os(macOS)
                                Image(nsImage: image)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(height: 150)
                                    .clipped()
                                    .cornerRadius(8)
                                #else
                                Image(uiImage: image)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(height: 150)
                                    .clipped()
                                    .cornerRadius(8)
                                #endif
                            } else {
                                Color.gray.opacity(0.2)
                                    .frame(height: 150)
                                    .cornerRadius(8)
                            }
                            
                            // Story ring
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(
                                    LinearGradient(
                                        gradient: Gradient(colors: [.red, .orange, .yellow, .green, .blue, .purple]),
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 4
                                )
                                .frame(height: 150)
                                .cornerRadius(8)
                        }
                    }
                }
            }
            .padding()
        }
    }
    
    private var filteredPosts: [Post] {
        if searchText.isEmpty {
            return app.posts
        } else {
            return app.posts.filter { post in
                post.caption.localizedCaseInsensitiveContains(searchText) ||
                post.author.username.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    private var filteredStories: [Story] {
        if searchText.isEmpty {
            return app.stories
        } else {
            return app.stories.filter { story in
                (story.caption?.localizedCaseInsensitiveContains(searchText) ?? false) ||
                story.author.username.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
}

#if DEBUG
struct ShareView_Previews: PreviewProvider {
    static var previews: some View {
        ShareView(isPresented: .constant(true)) { _, _ in }
            .environmentObject(AppState.bootstrap())
    }
}
#endif
