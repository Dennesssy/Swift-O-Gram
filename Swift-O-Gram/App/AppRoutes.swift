// !ai review
//
//  AppRoutes.swift
//  Swift-O-Gram (InstaMacPro-style scaffold)
//
//  Centralized navigation enums for decoupled routing.

import Foundation

enum AppRoute: Hashable {
    case feed
    case create
    case profile
    // Future: editor(imageId: UUID), inspector(tab: InspectorTab)
}
