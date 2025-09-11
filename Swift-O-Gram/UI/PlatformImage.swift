//
//  PlatformImage.swift
//  Swift-O-Gram
//
//  Cross-platform image typealias for SwiftUI Image initializers.

#if os(macOS)
import AppKit
typealias PlatformImage = NSImage
#else
import UIKit
typealias PlatformImage = UIImage
#endif

