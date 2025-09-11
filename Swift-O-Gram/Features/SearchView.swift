//
//  SearchView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI

struct SearchView: View {
    @EnvironmentObject var app: AppState
    @State private var searchText = ""
    @State private var selectedCategory: SearchCategory = .posts
    
    enum SearchCategory: String, CaseIterable {
        case posts = "Posts"
        case people = "People"
        case tags = "Tags"
    }
    
    var body: some View {
        VStack {
            // Search bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                
                TextField("Search", text: $searchText)
                    .onSubmit {
                        // Perform search when user taps return
                    }
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color(.gray).opacity(0.2)))
            .padding(.horizontal)
            
            // Search categories
            Picker("Category", selection: $selectedCategory) {
                ForEach(SearchCategory.allCases, id: \.self) { category in
                    Text(category.rawValue).tag(category)
                }
            }
            .pickerStyle(.segmented)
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
                // Show search results based on category
                switch selectedCategory {
                case .posts:
                    PostsSearchResultsView(searchText: searchText)
                case .people:
                    PeopleSearchResultsView(searchText: searchText)
                case .tags:
                    TagsSearchResultsView(searchText: searchText)
                }
            }
        }
        .navigationTitle("Search")
    }
}

struct PostsSearchResultsView: View {
    let searchText: String
    @EnvironmentObject var app: AppState
    
    private var filteredPosts: [Post] {
        app.posts.filter { post in
            post.caption.localizedCaseInsensitiveContains(searchText) ||
            post.author.username.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var body: some View {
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

struct PeopleSearchResultsView: View {
    let searchText: String
    @EnvironmentObject var app: AppState
    
    private var filteredUsers: [User] {
        let allAuthors = app.posts.map { $0.author }
        let uniqueAuthors = Array(Set(allAuthors))
        return uniqueAuthors.filter { user in
            user.username.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var body: some View {
        ScrollView {
            LazyVStack {
                ForEach(filteredUsers) { user in
                    HStack {
                        AvatarView(user: user)
                        VStack(alignment: .leading) {
                            Text(user.username)
                                .font(.headline)
                            Text("User")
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
            .padding()
        }
    }
}

struct TagsSearchResultsView: View {
    let searchText: String
    
    // Sample hashtags for demonstration
    private var filteredTags: [String] {
        let tags = ["#photography", "#nature", "#art", "#travel", "#food", "#fashion", "#portrait", "#landscape", "#streetphotography", "#wildlife"]
        return tags.filter { tag in
            tag.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var body: some View {
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 8) {
                ForEach(filteredTags, id: \.self) { tag in
                    Text(tag)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(20)
                }
            }
            .padding()
        }
    }
}

#Preview {
    SearchView()
        .environmentObject(AppState.bootstrap())
}
