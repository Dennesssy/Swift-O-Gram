//
//  ContentView.swift
//  Swift-O-Gram
//
//  Created by Dennis Stewart Jr. on 8/20/25.
//

import SwiftUI
import PhotosUI
#if os(macOS)
import AppKit
#endif
import UniformTypeIdentifiers
import AVFoundation

enum LayoutMode: String, CaseIterable, Hashable, Identifiable {
    case grid
    case detail
    var id: String { rawValue }
}

struct ContentView: View {
    @EnvironmentObject var app: AppState
    @EnvironmentObject var notifications: AppNotifications
    @State private var selectedTab: Tab = .feed
    @State private var selectedPostID: UUID?
    @State private var gridItemSize: CGFloat = 120
    @State private var importItem: PhotosPickerItem?
    @State private var layoutMode: LayoutMode = .grid
    @State private var showingPromptSheet: Bool = false
    @State private var promptText: String = ""
    @State private var showingCreateView = false

    enum Tab: String, CaseIterable {
        case feed = "house"
        case search = "magnifyingglass"
        case create = "plus.square"
        case reels = "play.rectangle"
        case profile = "person"
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            // Feed Tab
            NavigationView {
                FeedTabView(selectedPostID: $selectedPostID, gridItemSize: $gridItemSize, layoutMode: $layoutMode)
                    .navigationTitle("Swift‑O‑Gram")
            }
            .tabItem {
                Image(systemName: Tab.feed.rawValue)
                Text("Home")
            }
            .tag(Tab.feed)

            // Search Tab
            NavigationView {
                SearchTabView()
                    .navigationTitle("Search")
            }
            .tabItem {
                Image(systemName: Tab.search.rawValue)
                Text("Search")
            }
            .tag(Tab.search)

            // Create Tab
            NavigationView {
                CreateView()
                    .navigationTitle("Create")
            }
            .tabItem {
                Image(systemName: Tab.create.rawValue)
                Text("Create")
            }
            .tag(Tab.create)

            // Reels Tab
            NavigationView {
                ReelsTabView()
                    .navigationTitle("Reels")
            }
            .tabItem {
                Image(systemName: Tab.reels.rawValue)
                Text("Reels")
            }
            .tag(Tab.reels)

            // Profile Tab
            NavigationView {
                ProfileTabView()
                    .navigationTitle("Profile")
            }
            .tabItem {
                Image(systemName: Tab.profile.rawValue)
                Text("Profile")
            }
            .tag(Tab.profile)
        }
        .sheet(isPresented: $showingPromptSheet) {
            PromptSheetView(prompt: $promptText, isPresented: $showingPromptSheet)
        }
        .onAppear {
            // Toast overlay
            _ = ToastOverlayView(notifications: notifications)
        }
    }
}

// MARK: - Feed Tab View
struct FeedTabView: View {
    @EnvironmentObject var app: AppState
    @EnvironmentObject var notifications: AppNotifications
    @Binding var selectedPostID: UUID?
    @Binding var gridItemSize: CGFloat
    @Binding var layoutMode: LayoutMode
    @State private var importItem: PhotosPickerItem?
    @State private var showingPromptSheet: Bool = false
    @State private var promptText: String = ""
    @State private var showingStoryCreation = false
    @State private var showingStoryViewer = false
    @State private var selectedStoryUser: User?

    var body: some View {
        VStack(spacing: 0) {
            // Stories strip under toolbar
            StoriesStripView(selectedPostID: $selectedPostID, showingStoryCreation: $showingStoryCreation, showingStoryViewer: $showingStoryViewer, selectedStoryUser: $selectedStoryUser)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(.thinMaterial)
            Divider()
            Group {
                if app.libraryFilter == .messages {
                    MessagesView()
                } else if layoutMode == .grid {
                    LibraryGridView(itemSize: $gridItemSize, selectedPostID: $selectedPostID)
                } else {
                    if let binding = detailBinding() {
                        InspectorView(post: binding)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .padding()
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "photo")
                            Text("Select a photo to view details")
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
        }
        .searchable(text: $app.searchQuery, placement: .toolbar, prompt: "Search captions, #tags, @mentions")
        .toolbar {
            ToolbarItem(placement: .navigation) {
                PhotosPicker(selection: $importItem, matching: .images) {
                    Label("Import", systemImage: "square.and.arrow.down")
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Picker("Layout", selection: $layoutMode) {
                    Label("Grid", systemImage: "square.grid.3x3").tag(LayoutMode.grid)
                    Label("Detail", systemImage: "rectangle.split.2x1").tag(LayoutMode.detail)
                }
                .pickerStyle(.segmented)
                .frame(width: 160)
                .help("Switch between grid and detail views")
            }
            ToolbarItem(placement: .automatic) {
                if layoutMode == .grid {
                    HStack(spacing: 8) {
                        Image(systemName: "minus.magnifyingglass")
                        Slider(value: $gridItemSize, in: 60...220, step: 10)
                            .frame(width: 140)
                        Image(systemName: "plus.magnifyingglass")
                    }
                    .help("Zoom thumbnails")
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Picker("Sort", selection: $app.sortMode) {
                    Text("Newest").tag(SearchSortMode.newest)
                    Text("Oldest").tag(SearchSortMode.oldest)
                    Text("Top Likes").tag(SearchSortMode.topLikes)
                    Text("Most Comments").tag(SearchSortMode.mostComments)
                    Text("Liked").tag(SearchSortMode.liked)
                }
                .pickerStyle(.menu)
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    app.isMuted.toggle()
                } label: {
                    Label(app.isMuted ? "Unmute" : "Mute", systemImage: app.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                }
                .help("Toggle audio playback")
            }
            #if os(macOS)
            ToolbarItem(placement: .automatic) {
                Button(action: { ToolbarCustomizer.customizeToolbar() }) {
                    Label("Customize Toolbar", systemImage: "slider.horizontal.3")
                }
                .help("Customize the toolbar")
            }
            #endif
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button("Generate Image from Prompt…") {
                        showingPromptSheet = true
                    }
                    #if os(macOS)
                    Divider()
                    Button("Customize Toolbar…") {
                        ToolbarCustomizer.customizeToolbar()
                    }
                    #endif
                } label: {
                    Label("AI", systemImage: "sparkles")
                }
            }
        }
        .onChange(of: importItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    await MainActor.run { app.createPost(imageData: data, caption: "") }
                    notifications.success("Imported Photo")
                }
                await MainActor.run { self.importItem = nil }
            }
        }
        .sheet(isPresented: $showingPromptSheet) {
            PromptSheetView(prompt: $promptText, isPresented: $showingPromptSheet)
        }
        .sheet(isPresented: $showingStoryCreation) {
            StoryCreationView(isPresented: $showingStoryCreation)
        }
        .sheet(isPresented: $showingStoryViewer) {
            if let user = selectedStoryUser {
                StoryViewerView(isPresented: $showingStoryViewer, user: user)
            }
        }
        .onDrop(of: [UTType.fileURL.identifier, UTType.image.identifier], isTargeted: nil) { providers in
            Task {
                let urls = await resolveDroppedURLs(from: providers)
                await app.importImageURLs(urls)
            }
            return true
        }
    }

    private func detailBinding() -> Binding<Post>? {
        if let id = selectedPostID, let idx = app.posts.firstIndex(where: { $0.id == id }) {
            return $app.posts[idx]
        }
        if let first = app.filteredPostIDs.first, let idx = app.posts.firstIndex(where: { $0.id == first }) {
            return $app.posts[idx]
        }
        return nil
    }

    // MARK: - Drop helpers

    private func resolveDroppedURLs(from providers: [NSItemProvider]) async -> [URL] {
        let imageUTIs = ["public.jpeg", "public.png", "public.tiff", "public.heic", "public.image"]
        return await withTaskGroup(of: URL?.self) { group in
            for item in providers {
                group.addTask {
                    // File URL path
                    if item.hasItemConformingToTypeIdentifier("public.file-url") {
                        let url: URL? = await withCheckedContinuation { cont in
                            item.loadItem(forTypeIdentifier: "public.file-url", options: nil) { obj, _ in
                                if let data = obj as? Data,
                                   let str = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
                                   let url = URL(string: str) {
                                    cont.resume(returning: url)
                                } else if let url = obj as? URL {
                                    cont.resume(returning: url)
                                } else {
                                    cont.resume(returning: nil)
                                }
                            }
                        }
                        if let url { return url }
                    }
                    // Image UTIs path
                    for uti in imageUTIs where item.hasItemConformingToTypeIdentifier(uti) {
                        let maybe: URL? = await withCheckedContinuation { cont in
                            item.loadItem(forTypeIdentifier: uti, options: nil) { obj, _ in
                                if let url = obj as? URL {
                                    cont.resume(returning: url)
                                } else if let data = obj as? Data {
                                    let ext: String
                                    switch uti {
                                    case "public.png": ext = "png"
                                    case "public.jpeg": ext = "jpg"
                                    case "public.tiff": ext = "tiff"
                                    case "public.heic": ext = "heic"
                                    default: ext = "img"
                                    }
                                    let tmp = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(UUID().uuidString + "." + ext)
                                    try? data.write(to: tmp)
                                    cont.resume(returning: tmp)
                                } else {
                                    cont.resume(returning: nil)
                                }
                            }
                        }
                        if let maybe { return maybe }
                    }
                    return nil
                }
            }
            var result: [URL] = []
            for await u in group { if let u { result.append(u) } }
            return result
        }
    }
}

// MARK: - Search Tab View
struct SearchTabView: View {
    @EnvironmentObject var app: AppState
    @State private var searchText = ""
    
    var body: some View {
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
            
            // Search results
            if searchText.isEmpty {
                // Show trending content when no search
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Trending")
                            .font(.title2)
                            .bold()
                            .padding(.horizontal)
                        
                        // Trending hashtags
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Popular Tags")
                                .font(.headline)
                            
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 8) {
                                ForEach(["#photography", "#nature", "#art", "#travel", "#food", "#fashion"], id: \.self) { tag in
                                    Text(tag)
                                        .padding(.vertical, 6)
                                        .padding(.horizontal, 12)
                                        .background(Color.blue.opacity(0.1))
                                        .cornerRadius(20)
                                }
                            }
                        }
                        .padding(.horizontal)
                        
                        // Suggested users
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Suggested for You")
                                .font(.headline)
                            
                            ForEach(app.posts.prefix(3)) { post in
                                HStack {
                                    AvatarView(user: post.author)
                                    VStack(alignment: .leading) {
                                        Text(post.author.username)
                                            .font(.headline)
                                        Text("Suggested")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Button("Follow") {
                                        // Follow action
                                    }
                                    .buttonStyle(.bordered)
                                }
                                .padding()
                                .background(Color.platformBackground)
                                .cornerRadius(10)
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            } else {
                // Show search results
                ScrollView {
                    LazyVStack {
                        ForEach(filteredPosts) { post in
                            NavigationLink(destination: PostDetailView(post: post)) {
                                HStack {
                                    if let imageData = post.imageData,
                                       let image = PlatformImage(data: imageData) {
                                        #if os(macOS)
                                        Image(nsImage: image)
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                            .frame(width: 60, height: 60)
                                            .clipped()
                                            .cornerRadius(8)
                                        #else
                                        Image(uiImage: image)
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                            .frame(width: 60, height: 60)
                                            .clipped()
                                            .cornerRadius(8)
                                        #endif
                                    } else {
                                        Color.gray.opacity(0.2)
                                            .frame(width: 60, height: 60)
                                            .cornerRadius(8)
                                    }
                                    
                                    VStack(alignment: .leading) {
                                        Text(post.author.username)
                                            .font(.headline)
                                        Text(post.caption)
                                            .font(.subheadline)
                                            .lineLimit(2)
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    Spacer()
                                }
                                .padding()
                                .background(Color.platformBackground)
                                .cornerRadius(10)
                            }
                        }
                    }
                    .padding()
                }
            }
        }
    }
    
    private var filteredPosts: [Post] {
        app.posts.filter { post in
            post.caption.localizedCaseInsensitiveContains(searchText) ||
            post.author.username.localizedCaseInsensitiveContains(searchText)
        }
    }
}

// MARK: - Reels Tab View
struct ReelsTabView: View {
    var body: some View {
        VStack {
            Text("Reels")
                .font(.largeTitle)
                .foregroundColor(.secondary)
            
            Text("Video content coming soon")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Profile Tab View
struct ProfileTabView: View {
    @EnvironmentObject var app: AppState
    
    var myPosts: [Post] { app.posts.filter { $0.author.id == app.me.id } }
    
    let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]
    
    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    AvatarView(user: app.me, size: 80)
                    VStack(alignment: .leading) {
                        Text("@\(app.me.username)")
                            .font(.title2)
                            .bold()
                        HStack(spacing: 16) {
                            VStack {
                                Text("\(app.posts.count)")
                                    .font(.headline)
                                Text("Posts")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            VStack {
                                Text("0")
                                    .font(.headline)
                                Text("Followers")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            VStack {
                                Text("0")
                                    .font(.headline)
                                Text("Following")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .font(.subheadline)
                    }
                    Spacer()
                }
                .padding(.horizontal)
                
                Text("Bio description goes here")
                    .padding(.horizontal)
                
                Button("Edit Profile") {
                    // Edit profile action
                }
                .buttonStyle(.bordered)
                .padding(.horizontal)
                
                Divider()
                
                LazyVGrid(columns: columns, spacing: 2) {
                    // Iterate indices so we avoid copying Post arrays and can reference bindings if needed
                    let userPostIndices = app.posts.indices.filter { app.posts[$0].author.id == app.me.id }
                    ForEach(userPostIndices, id: \.self) { idx in
                        PostImageView(post: app.posts[idx])
                            .frame(height: 110)
                            .clipped()
                    }
                }
            }
        }
    }
}

// MARK: - Post Detail View
struct PostDetailView: View {
    let post: Post
    @EnvironmentObject var app: AppState
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Post header
                HStack {
                    AvatarView(user: post.author)
                    VStack(alignment: .leading) {
                        Text(post.author.username)
                            .font(.headline)
                        Text(post.createdAt, style: .date)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                
                // Post image
                PostImageView(post: post)
                    .frame(maxWidth: .infinity)
                    .aspectRatio(1, contentMode: .fit)
                    .clipped()
                    .cornerRadius(12)
                
                // Post actions
                HStack(spacing: 16) {
                    Button(action: {
                        // Like action
                    }) {
                        Image(systemName: "heart")
                            .font(.system(size: 22))
                    }
                    Button(action: {
                        // Comment action
                    }) {
                        Image(systemName: "bubble.right")
                            .font(.system(size: 22))
                    }
                    Button(action: {
                        // Share action
                    }) {
                        Image(systemName: "paperplane")
                            .font(.system(size: 22))
                    }
                    Spacer()
                    Button(action: {
                        // Save action
                    }) {
                        Image(systemName: "bookmark")
                            .font(.system(size: 22))
                    }
                }
                
                // Post info
                Text("\(post.likeCount) likes")
                    .font(.subheadline)
                    .bold()
                
                if !post.caption.isEmpty {
                    Text(post.caption)
                        .font(.subheadline)
                }
                
                // Comments
                if !post.comments.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Comments")
                            .font(.headline)
                        
                        ForEach(post.comments) { comment in
                            HStack {
                                AvatarView(user: comment.user, size: 24)
                                VStack(alignment: .leading) {
                                    Text(comment.user.username)
                                        .font(.subheadline)
                                        .bold()
                                    Text(comment.text)
                                        .font(.subheadline)
                                }
                                Spacer()
                                Text(comment.createdAt, style: .time)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                
                // Add comment
                HStack {
                    TextField("Add a comment...", text: .constant(""))
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    Button("Post") {
                        // Post comment action
                    }
                }
            }
            .padding()
        }
        .navigationTitle("Post")
    }
}

#Preview {
    ContentView().environmentObject(AppState.bootstrap())
}
