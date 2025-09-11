//
//  SidebarView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 8/22/25.
//

import SwiftUI

struct SidebarView: View {
    @EnvironmentObject var app: AppState
    @State private var selection: LibrarySection? = .allPhotos
    
    var body: some View {
        List(selection: $selection) {
            Section("Library") {
                NavigationLink(value: LibrarySection.allPhotos) {
                    Label("All Photos", systemImage: "photo.on.rectangle")
                }
                NavigationLink(value: LibrarySection.favorites) {
                    Label("Favorites", systemImage: "heart.fill")
                }
                NavigationLink(value: LibrarySection.myPosts) {
                    Label("My Posts", systemImage: "person")
                }
                
                NavigationLink(value: LibrarySection.messages) {
                    Label("Messages", systemImage: "message")
                }
                .badge(app.getUnreadMessageCount())
                
                NavigationLink(value: LibrarySection.imageStudio) {
                    Label("Image Studio", systemImage: "wand.and.stars")
                }
            }
        }
        .listStyle(SidebarListStyle())
        .onChange(of: selection) { _, newValue in
            app.libraryFilter = newValue
        }
    }
}

// Extension to AppState to get unread message count
extension AppState {
    func getUnreadMessageCount() -> Int {
        // In a real implementation, this would count actual unread messages
        // For now, we'll return a sample count
        return 3
    }
}