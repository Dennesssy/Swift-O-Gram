//
//  InspectorView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI

struct InspectorView: View {
    @EnvironmentObject var app: AppState
    @Binding var post: Post
    @EnvironmentObject var notifications: AppNotifications
    @State private var commentText: String = ""

    var body: some View {
        GeometryReader { proxy in
            let isWide = proxy.size.width > 520
            Form {
                if isWide {
                    HStack(alignment: .top, spacing: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            header
                            PostImageView(post: post).clipShape(RoundedRectangle(cornerRadius: 10))
                            actions
                        }
                        VStack(alignment: .leading, spacing: 8) { detailsAndComments }
                        .frame(minWidth: 220)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        header
                        PostImageView(post: post).clipShape(RoundedRectangle(cornerRadius: 10))
                        detailsAndComments
                        actions
                    }
                }
            }
            .padding()
        }
    }

    @ViewBuilder private func ShareButton() -> some View {
        if let data = post.imageData, let img = PlatformImage(data: data) {
            #if os(macOS)
            let image = Image(nsImage: img)
            ShareLink(item: image, preview: SharePreview("Post", image: image)) {
                Label("Share", systemImage: "square.and.arrow.up")
            }
            #else
            let image = Image(uiImage: img)
            ShareLink(item: image, preview: SharePreview("Post", image: image)) {
                Label("Share", systemImage: "square.and.arrow.up")
            }
            #endif
        }
    }

    private var header: some View {
        HStack {
            AvatarView(user: post.author)
            Text(post.author.username).bold()
            Spacer()
            Text(post.createdAt, style: .date).foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private var detailsAndComments: some View {
        Text(app.highlightedCaption(for: post))
        Divider()
        if !post.comments.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("Comments").font(.headline)
                ForEach(post.comments.suffix(10)) { c in
                    HStack { Text(c.user.username).bold(); Text(c.text) }
                }
            }
        }
        HStack {
            TextField("Add a comment…", text: $commentText)
            Button("Post") { addComment() }
        }
    }

    private var actions: some View {
        HStack(spacing: 16) {
            Button { toggleLike() } label: {
                Label("Like", systemImage: post.isLikedByMe ? "heart.fill" : "heart")
                    .foregroundStyle(post.isLikedByMe ? .red : .primary)
            }
            ShareButton()
            Button {
                Task {
                    guard post.imageData != nil else { return }
                    let req = GenerationRequest(mode: .imageToImage, prompt: "Make a cinematic variant", width: 1024, height: 1024)
                    let svc = OpenAIImageGenerationService()
                    do {
                        let apiKey = (try? Keychain.get("openai_api_key")) ?? ""
                        let res = try await svc.generate(req, apiKey: apiKey)
                        #if os(macOS)
                        if let tiff = res.image.tiffRepresentation {
                            app.createPost(imageData: tiff, caption: "Variant of \(post.caption)")
                            notifications.success("Generated variant")
                        }
                        #else
                        if let png = res.image.pngData() {
                            app.createPost(imageData: png, caption: "Variant of \(post.caption)")
                            notifications.success("Generated variant")
                        }
                        #endif
                    } catch {
                        notifications.error("Generation failed: \(error.localizedDescription)")
                    }
                }
            } label: {
                Label("Generate Variant", systemImage: "wand.and.stars")
            }
        }
    }
    private func toggleLike() {
        post.isLikedByMe.toggle()
        post.likeCount += post.isLikedByMe ? 1 : -1
    }

    private func addComment() {
        let text = commentText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        let c = Comment(id: UUID(), user: app.me, text: text, createdAt: Date())
        post.comments.append(c)
        commentText = ""
    }
}

#Preview {
    InspectorView(post: .constant(Post.makePlaceholder(author: User.sample("user", hue: 0.5), caption: "Sample post", seed: 123)))
        .environmentObject(AppState.bootstrap())
        .environmentObject(AppNotifications())
}
