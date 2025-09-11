//
//  Swift_O_GramApp.swift
//  Swift-O-Gram
//
//  Created by Dennis Stewart Jr. on 8/20/25.
//

import SwiftUI
#if os(macOS)
import AppKit
#endif

@main
struct Swift_O_GramApp: App {
    @StateObject private var appState = AppState.bootstrap()
    @StateObject private var notifications = AppNotifications()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .environmentObject(notifications)
        }
        #if os(macOS)
        .commands {
            CommandMenu("View") {
                Button("Customize Toolbar…") {
                    ToolbarCustomizer.customizeToolbar()
                }
            }
        }
        #endif
    }
}
