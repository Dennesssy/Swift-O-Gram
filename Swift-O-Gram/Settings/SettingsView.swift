// !ai review
//
//  SettingsView.swift
//  Swift-O-Gram (InstaMacPro-style scaffold)
//

import SwiftUI

struct SettingsView: View {
    var body: some View {
        TabView {
            AIPreferencesPane()
                .tabItem { Label("AI", systemImage: "brain.head.profile") }
            InstagramPreferencesPane()
                .tabItem { Label("Instagram", systemImage: "camera") }
            AuthenticationPreferencesPane()
                .tabItem { Label("Authentication", systemImage: "lock.shield") }
            Text("Export Settings TBD").tabItem { Label("Export", systemImage: "square.and.arrow.up") }
            Text("Privacy Settings TBD").tabItem { Label("Privacy", systemImage: "hand.raised") }
        }
        .frame(minWidth: 680, minHeight: 440)
    }
}

#Preview { SettingsView() }