//
//  ToolbarCustomization.swift
//  Swift-O-Gram
//
//  Presents the native macOS toolbar customization palette.
//

import SwiftUI
#if os(macOS)
import AppKit
#endif

enum ToolbarCustomizer {
    static func customizeToolbar() {
        #if os(macOS)
        if let window = NSApp.keyWindow ?? NSApp.windows.first {
            window.toolbar?.allowsUserCustomization = true
            window.toolbar?.runCustomizationPalette(nil)
        }
        #endif
    }
}
