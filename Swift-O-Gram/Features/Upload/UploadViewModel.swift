// !ai review
//
//  UploadViewModel.swift
//  Swift-O-Gram (InstaMacPro-style scaffold)
//
//  Validates UTTypes, dedups, normalizes color space; emits results to AppModel.

import Foundation
import Combine

@MainActor
final class UploadViewModel: ObservableObject {
    @Published var isImporting: Bool = false
    @Published var lastImportedCount: Int = 0

    func importItems(urls: [URL]) async {
        isImporting = true
        defer { isImporting = false }
        // TODO: Validate UTTypes and persist originals
        lastImportedCount = urls.count
    }
}
