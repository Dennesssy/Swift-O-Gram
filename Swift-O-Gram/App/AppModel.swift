// !ai review
//
//  AppModel.swift
//  Swift-O-Gram (InstaMacPro-style scaffold)
//
//  Note: This file is not yet wired into the Xcode project. It's a scaffold per obsbuild instructions.

import Foundation
import Combine
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published var route: AppRoute? = nil
    @Published var isBusy: Bool = false
    @Published var lastError: Error? = nil

    // Editor/Chat/Export orchestration flags
    @Published var canUndo: Bool = false
    @Published var canRedo: Bool = false

    init() {}
}
