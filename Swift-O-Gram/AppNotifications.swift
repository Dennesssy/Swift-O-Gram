//
//  AppNotifications.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import Foundation
import SwiftUI
import Combine

@MainActor
final class AppNotifications: ObservableObject {
    @Published var messages: [NotificationMessage] = []
    private var ttlTimers: [UUID: Timer] = [:]
    
    struct NotificationMessage: Identifiable {
        let id = UUID()
        let type: NotificationType
        let title: String
        let message: String
        let timestamp = Date()
        var isRead = false
    }
    
    enum NotificationType {
        case info
        case success
        case warning
        case error
    }
    
    func post(_ type: NotificationType, title: String, message: String, autoDismiss: TimeInterval? = 3.0) {
        let notification = NotificationMessage(type: type, title: title, message: message)
        messages.append(notification)
        
        // Auto-dismiss after specified time
        if let ttl = autoDismiss {
            let timer = Timer.scheduledTimer(withTimeInterval: ttl, repeats: false) { [weak self] _ in
                self?.dismiss(id: notification.id)
            }
            ttlTimers[notification.id] = timer
        }
    }
    
    func info(_ message: String, title: String = "Info") {
        post(.info, title: title, message: message)
    }
    
    func success(_ message: String, title: String = "Success") {
        post(.success, title: title, message: message)
    }
    
    func warning(_ message: String, title: String = "Warning") {
        post(.warning, title: title, message: message)
    }
    
    func error(_ message: String, title: String = "Error") {
        post(.error, title: title, message: message, autoDismiss: nil) // Errors don't auto-dismiss
    }
    
    func dismiss(id: UUID) {
        messages.removeAll { $0.id == id }
        ttlTimers[id]?.invalidate()
        ttlTimers.removeValue(forKey: id)
    }
    
    func clearAll() {
        messages.removeAll()
        ttlTimers.values.forEach { $0.invalidate() }
        ttlTimers.removeAll()
    }
}