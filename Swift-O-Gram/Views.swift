//
//  Views.swift
//  Swift-O-Gram
//
//  Created by GitHub Copilot on 8/20/25.
//

import SwiftUI
import PhotosUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

// MARK: - Small UI building blocks

struct AvatarView: View {
    let user: User
    var size: CGFloat = 32

    var body: some View {
        Circle()
            .fill(Color(hue: user.avatarHue, saturation: 0.7, brightness: 0.9))
            .overlay(Text(String(user.username.prefix(1).uppercased())).font(.caption.bold()).foregroundStyle(.white))
            .frame(width: size, height: size)
            .accessibilityLabel("Avatar of \(user.username)")
    }
}

struct GradientPlaceholder: View {
    let seed: Int
    var body: some View {
        let h1 = Double((seed % 100)) / 100.0
        let h2 = Double(((seed * 31) % 100)) / 100.0
        Rectangle()
            .fill(LinearGradient(colors: [Color(hue: h1, saturation: 0.7, brightness: 0.9), Color(hue: h2, saturation: 0.7, brightness: 0.7)], startPoint: .topLeading, endPoint: .bottomTrailing))
    }
}

struct PostImageView: View {
    let post: Post
    var body: some View {
        Group {
            if let data = post.imageData, let img = PlatformImage(data: data) {
                #if os(macOS)
                Image(nsImage: img).resizable().scaledToFill()
                #else
                Image(uiImage: img).resizable().scaledToFill()
                #endif
            } else {
                GradientPlaceholder(seed: post.placeholderSeed)
            }
        }
        .frame(maxWidth: .infinity)
        .aspectRatio(1, contentMode: .fit)
        .clipped()
    }
}

// MARK: - Post Card

struct PostCardView: View {
    @EnvironmentObject var app: AppState
    @Binding var post: Post
    @State private var commentText: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                AvatarView(user: post.author)
                VStack(alignment: .leading) {
                    Text(post.author.username).font(.subheadline.bold())
                    Text(post.createdAt, style: .time).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Menu {
                    Button(role: .destructive) { app.deletePost(post) } label: {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis").rotationEffect(.degrees(90))
                }
                .foregroundStyle(.primary)
            }
            .padding(.horizontal)

            PostImageView(post: post)

            HStack(spacing: 16) {
                Button(action: {
                    post.isLikedByMe.toggle()
                    post.likeCount += post.isLikedByMe ? 1 : -1
                }) {
                    Image(systemName: post.isLikedByMe ? "heart.fill" : "heart")
                        .foregroundStyle(post.isLikedByMe ? .red : .primary)
                        .font(.system(size: 22))
                }
                Button(action: { /* comment focus */ }) { Image(systemName: "bubble.right").font(.system(size: 22)) }
                Spacer()
                if let data = post.imageData, let img = PlatformImage(data: data) {
                    #if os(macOS)
                    ShareLink(item: Image(nsImage: img), preview: SharePreview("Post", image: Image(nsImage: img))) {
                        Image(systemName: "square.and.arrow.up").font(.system(size: 22))
                    }
                    #else
                    ShareLink(item: Image(uiImage: img), preview: SharePreview("Post", image: Image(uiImage: img))) {
                        Image(systemName: "square.and.arrow.up").font(.system(size: 22))
                    }
                    #endif
                }
            }
            .padding(.horizontal)

            Text("\(post.likeCount) likes").font(.subheadline.bold()).padding(.horizontal)

        if !post.caption.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
            // Show highlighted caption per current search
            Text(app.highlightedCaption(for: post))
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
                    }
                }
                .padding(.horizontal)
            }

            if !post.comments.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(post.comments.suffix(3)) { c in
                        HStack(spacing: 6) {
                            Text(c.user.username).font(.subheadline.bold())
                            Text(c.text)
                        }
                    }
                }.padding(.horizontal)
            }

            HStack {
                TextField("Add a comment...", text: $commentText)
                    .textFieldStyle(.roundedBorder)
                Button("Post") {
                    let text = commentText.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !text.isEmpty else { return }
                    let c = Comment(id: UUID(), user: app.me, text: text, createdAt: Date())
                    post.comments.append(c)
                    commentText = ""
                }
            }.padding(.horizontal)

            Divider()
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Screens

struct FeedView: View {
    @EnvironmentObject var app: AppState
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 0) {
                    let ids = app.filteredPostIDs
                    ForEach(ids, id: \.self) { id in
                        if let idx = app.posts.firstIndex(where: { $0.id == id }) {
                            PostCardView(post: $app.posts[idx])
                        }
                    }
                }
            }
            .navigationTitle("Swift‑O‑Gram")
            .searchable(text: $app.searchQuery, placement: .toolbar, prompt: "Search captions, #tags, @mentions")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Picker("Scope", selection: $app.searchScope) {
                        Text("All").tag(AppState.SearchScope.all)
                        Text("# Hashtags").tag(AppState.SearchScope.hashtags)
                        Text("@ Mentions").tag(AppState.SearchScope.mentions)
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 300)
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
            }
            .onDrop(of: ["public.file-url"], isTargeted: nil) { providers in
                Task {
                    var urls: [URL] = []
                    for item in providers {
                        _ = item.loadObject(ofClass: URL.self) { url, _ in
                            if let url { urls.append(url) }
                        }
                    }
                    await app.importImageURLs(urls)
                }
                return true
            }
        }
    }
}

struct CreateView: View {
    @EnvironmentObject var app: AppState
    @EnvironmentObject var notifications: AppNotifications
    @State private var caption: String = ""
    @State private var selection: PhotosPickerItem?
    @State private var pickedData: Data?
    @State private var exportPreset: ExportPreset = .square1080

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Group {
                    if let data = pickedData, let img = PlatformImage(data: data) {
                        #if os(macOS)
                        Image(nsImage: img).resizable().scaledToFit()
                        #else
                        Image(uiImage: img).resizable().scaledToFit()
                        #endif
                    } else {
                        GradientPlaceholder(seed: 42).aspectRatio(1, contentMode: .fit)
                            .overlay(Text("Pick a Photo").font(.headline).foregroundStyle(.white).shadow(radius: 4))
                    }
                }
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)

                PhotosPicker(selection: $selection, matching: .images) {
                    Label("Choose Photo", systemImage: "photo")
                }

                Picker("Export Preset", selection: $exportPreset) {
                    ForEach(ExportPreset.allCases) { p in
                        Text(p.rawValue.replacingOccurrences(of: "_", with: " ")).tag(p)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                TextField("Write a caption", text: $caption)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal)

                HStack {
                    Button(action: {
                        app.createPost(imageData: pickedData, caption: caption)
                        caption = ""
                        pickedData = nil
                        notifications.success("Post Created")
                    }) { Text("Post").frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent)

                    Button("Export JPEG") {
                        guard let data = pickedData else { return }
                        let svc = ExportService()
                        if let jpeg = try? svc.exportJPEG(data, preset: exportPreset) {
                            let panel = NSSavePanel()
                            panel.allowedContentTypes = [.jpeg]
                            panel.nameFieldStringValue = "swiftogram_\(exportPreset.rawValue).jpg"
                            if panel.runModal() == .OK, let url = panel.url {
                                try? jpeg.write(to: url)
                            }
                        }
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.horizontal)

                Spacer()
            }
            .navigationTitle("Create")
        }
        .onChange(of: selection) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    await MainActor.run { pickedData = data }
                }
            }
        }
    }
}

// MARK: - Root Content

struct RootTabView: View {
    var body: some View {
        TabView {
            FeedView()
                .tabItem { Label("Feed", systemImage: "house") }
            CreateView()
                .tabItem { Label("Create", systemImage: "plus.square") }
            ProfileView()
                .tabItem { Label("Profile", systemImage: "person") }
        }
    }
}

#Preview {
    RootTabView().environmentObject(AppState.bootstrap())
}


// LibraryGridView moved to LibraryGridView.swift

// MARK: - Stories Strip

struct StoriesStripView: View {
    @EnvironmentObject var app: AppState
    @Binding var selectedPostID: UUID?
    @Binding var showingStoryCreation: Bool
    @Binding var showingStoryViewer: Bool
    @Binding var selectedStoryUser: User?

    // Get unique authors who have stories
    private var storyAuthors: [User] {
        var seen = Set<UUID>()
        var authors: [User] = []
        
        // First add authors who have stories
        for story in app.stories {
            if !seen.contains(story.author.id) {
                seen.insert(story.author.id)
                authors.append(story.author)
            }
        }
        
        // Then add authors from posts who don't have stories
        for p in app.posts {
            if !seen.contains(p.author.id) {
                seen.insert(p.author.id)
                authors.append(p.author)
            }
        }
        
        return authors
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                // "Your Story" button
                VStack(spacing: 6) {
                    Button(action: { 
                        showingStoryCreation = true
                    }) {
                        AvatarView(user: app.me, size: 44)
                            .overlay(
                                Circle().stroke(Color.blue, lineWidth: 2)
                            )
                            .overlay(
                                Image(systemName: "plus")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(.white)
                                    .background(Circle().fill(Color.blue).frame(width: 20, height: 20))
                                    .offset(x: 15, y: 15)
                                , alignment: .bottomTrailing
                            )
                    }
                    Text("Your Story").font(.caption2).lineLimit(1)
                        .frame(width: 60)
                }
                
                ForEach(storyAuthors, id: \.id) { user in
                    VStack(spacing: 6) {
                        Button(action: { 
                            // Check if user has stories
                            let userStories = app.stories.filter { $0.author.id == user.id && !$0.isExpired }
                            if !userStories.isEmpty {
                                // Show story viewer
                                selectedStoryUser = user
                                showingStoryViewer = true
                            } else {
                                selectLatestPost(for: user)
                            }
                        }) {
                            AvatarView(user: user, size: 44)
                                .overlay(
                                    Circle().stroke(
                                        LinearGradient(gradient: Gradient(colors: userStories(for: user).isEmpty ? [Color.gray, Color.gray] : [Color.pink, Color.orange]), startPoint: .topLeading, endPoint: .bottomTrailing), 
                                        lineWidth: 2
                                    )
                                )
                        }
                        Text(user.username).font(.caption2).lineLimit(1)
                            .frame(width: 60)
                    }
                }
            }
            .padding(.horizontal, 8)
        }
    }

    private func selectLatestPost(for user: User) {
        if let post = app.posts.filter({ $0.author.id == user.id }).sorted(by: { $0.createdAt > $1.createdAt }).first {
            selectedPostID = post.id
        }
    }
    
    // Get stories for a specific user
    private func userStories(for user: User) -> [Story] {
        return app.stories.filter { $0.author.id == user.id && !$0.isExpired }
    }
}


// InspectorView moved to InspectorView.swift

// MARK: - Horizontal Carousel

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

// MARK: - Prompt Sheet for AI Generation

struct PromptSheetView: View {
    @Binding var prompt: String
    @Binding var isPresented: Bool
    @EnvironmentObject var notifications: AppNotifications
    @EnvironmentObject var app: AppState

    @State private var sizeIndex: Int = 1
    private let sizes = [512, 768, 1024]

    var body: some View {
        VStack(spacing: 12) {
            Text("Generate Image with GPT Image Model").font(.headline)
            TextField("Describe the image…", text: $prompt)
                .textFieldStyle(.roundedBorder)
            Picker("Size", selection: $sizeIndex) {
                ForEach(0..<sizes.count, id: \.self) { idx in
                    Text("\(sizes[idx]) px").tag(idx)
                }
            }
            .pickerStyle(.segmented)

            HStack {
                Button("Cancel") { isPresented = false }
                Spacer()
                Button("Generate") {
                    isPresented = false
                    Task {
                        // Get the selected image model
                        let imageModel = UserDefaults.standard.string(forKey: "ImageModel") ?? "gpt-image-1"
                        let apiKey: String
                        
                        // Determine which API key to use based on selected model
                        if imageModel.contains("gemini") {
                            apiKey = (try? Keychain.get("gemini_api_key")) ?? ""
                        } else {
                            apiKey = (try? Keychain.get("openai_api_key")) ?? ""
                        }
                        
                        guard !apiKey.isEmpty else {
                            notifications.error("API key not configured. Please add your API key in Settings.")
                            return
                        }
                        
                        // Create image generation service based on selected model
                        let service: ImageGenerationService
                        if imageModel.contains("gemini") {
                            service = GeminiImageGenerationService()
                        } else {
                            service = OpenAIImageGenerationService()
                        }
                        
                        let sz = sizes[sizeIndex]
                        let req = GenerationRequest(mode: .textToImage, prompt: prompt, width: sz, height: sz)
                        do {
                            notifications.info("Generating image…")
                            let res = try await service.generate(req, apiKey: apiKey)
                            #if os(macOS)
                            if let tiff = res.image.tiffRepresentation {
                                app.createPost(imageData: tiff, caption: "Generated: \(prompt)")
                                notifications.success("Image generated and added to library")
                            }
                            #else
                            if let png = res.image.pngData() {
                                app.createPost(imageData: png, caption: "Generated: \(prompt)")
                                notifications.success("Image generated and added to library")
                            }
                            #endif
                        } catch {
                            notifications.error("Generation failed: \(error.localizedDescription)")
                        }
                    }
                }
            }
        }
        .padding()
        .frame(minWidth: 420)
    }
}
