//
//  ProfileView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var app: AppState
    @State private var selectedTab: ProfileTab = .posts
    @State private var showingEditProfile = false
    
    enum ProfileTab: String, CaseIterable {
        case posts = "grid.3x3"
        case reels = "play.rectangle"
        case tagged = "person.crop.rectangle"
    }
    
    var myPosts: [Post] { app.posts.filter { $0.author.id == app.me.id } }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Profile header
                HStack(spacing: 16) {
                    AvatarView(user: app.me, size: 80)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text(app.me.username)
                            .font(.title2)
                            .bold()
                        
                        HStack(spacing: 32) {
                            VStack {
                                Text("\(myPosts.count)")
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
                    }
                    
                    Spacer()
                }
                .padding(.horizontal)
                
                // Bio
                Text("Bio description goes here")
                    .padding(.horizontal)
                
                // Edit profile button
                Button("Edit Profile") {
                    showingEditProfile = true
                }
                .buttonStyle(.bordered)
                .padding(.horizontal)
                
                // Profile tabs
                Picker("Profile", selection: $selectedTab) {
                    ForEach(ProfileTab.allCases, id: \.self) { tab in
                        Image(systemName: tab.rawValue)
                            .tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                
                // Content based on selected tab
                switch selectedTab {
                case .posts:
                    PostsGridView(posts: myPosts)
                case .reels:
                    ReelsGridView()
                case .tagged:
                    TaggedGridView()
                }
            }
        }
        .navigationTitle("Profile")
        .sheet(isPresented: $showingEditProfile) {
            EditProfileView()
        }
    }
}

struct PostsGridView: View {
    let posts: [Post]
    
    var body: some View {
        GeometryReader { geometry in
            let itemWidth = (geometry.size.width - 32) / 3
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(itemWidth), spacing: 1), count: 3), spacing: 1) {
                ForEach(posts) { post in
                    NavigationLink(destination: PostDetailView(post: post)) {
                        PostImageView(post: post)
                            .frame(width: itemWidth, height: itemWidth)
                            .clipped()
                    }
                }
            }
            .padding(.horizontal)
        }
        .frame(height: 400)
    }
}

struct ReelsGridView: View {
    var body: some View {
        VStack {
            Text("No reels yet")
                .foregroundColor(.secondary)
            
            Button("Create your first reel") {
                // Create reel action
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct TaggedGridView: View {
    var body: some View {
        VStack {
            Text("No tagged posts yet")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct EditProfileView: View {
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var app: AppState
    @State private var username = ""
    @State private var bio = ""
    @State private var website = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section("Profile Photo") {
                    HStack {
                        AvatarView(user: app.me, size: 60)
                        Spacer()
                        Button("Change Profile Photo") {
                            // Change photo action
                        }
                    }
                }
                
                Section("Name") {
                    TextField("Username", text: $username)
                }
                
                Section("Bio") {
                    TextEditor(text: $bio)
                        .frame(height: 100)
                }
                
                Section("Website") {
                    TextField("Website", text: $website)
                }
                
                Section {
                    Button("Save") {
                        // Save profile action
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
            .navigationTitle("Edit Profile")

            .onAppear {
                username = app.me.username
                bio = "Bio description goes here"
                website = ""
            }
        }
    }
}


#Preview {
    ProfileView()
        .environmentObject(AppState.bootstrap())
}
