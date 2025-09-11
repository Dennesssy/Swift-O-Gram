//
//  FeedTabView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI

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
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button("Generate Image from Prompt…") {
                        showingPromptSheet = true
                    }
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
        .onDrop(of: [.fileURL, .image], isTargeted: nil) { providers in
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

#Preview {
    NavigationView {
        FeedTabView(selectedPostID: .constant(nil), gridItemSize: .constant(120), layoutMode: .constant(.grid))
            .environmentObject(AppState.bootstrap())
            .environmentObject(AppNotifications())
    }
}