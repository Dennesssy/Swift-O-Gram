//
//  Color+Platform.swift
//  Swift-O-Gram
//
//  Cross-platform convenience colors.

import SwiftUI

extension Color {
    static var platformBackground: Color {
        #if os(macOS)
        return Color(nsColor: .windowBackgroundColor)
        #else
        return Color(.systemBackground)
        #endif
    }
}

