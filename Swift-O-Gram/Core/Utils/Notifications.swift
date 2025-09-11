// !ai review
//
//  Notifications.swift
//  Swift-O-Gram
//
//  Lightweight in-app toast notification system.
//

import Foundation
import Combine
import SwiftUI

struct AppToast: Identifiable, Equatable {
    enum Style { case info, success, warning, error }
    let id = UUID()
    var title: String
    var message: String? = nil
    var style: Style = .info
    var duration: TimeInterval = 3.0
}

@MainActor
final class AppNotifications: ObservableObject {
    @Published private(set) var toasts: [AppToast] = []

    func show(_ toast: AppToast) {
        toasts.append(toast)
        scheduleAutoDismiss(id: toast.id, after: toast.duration)
    }

    func info(_ title: String, message: String? = nil, duration: TimeInterval = 3) { show(.init(title: title, message: message, style: .info, duration: duration)) }
    func success(_ title: String, message: String? = nil, duration: TimeInterval = 3) { show(.init(title: title, message: message, style: .success, duration: duration)) }
    func warn(_ title: String, message: String? = nil, duration: TimeInterval = 4) { show(.init(title: title, message: message, style: .warning, duration: duration)) }
    func error(_ title: String, message: String? = nil, duration: TimeInterval = 5) { show(.init(title: title, message: message, style: .error, duration: duration)) }

    func dismiss(_ id: UUID) { withAnimation { toasts.removeAll { $0.id == id } } }

    private func scheduleAutoDismiss(id: UUID, after: TimeInterval) {
        Task { try? await Task.sleep(nanoseconds: UInt64(after * 1_000_000_000)); await MainActor.run { self.dismiss(id) } }
    }
}

struct ToastOverlayView: View {
    @ObservedObject var notifications: AppNotifications

    var body: some View {
        VStack(alignment: .center, spacing: 8) {
            ForEach(notifications.toasts) { toast in
                ToastView(toast: toast) { notifications.dismiss(toast.id) }
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(.top, 12)
        .frame(maxWidth: .infinity)
        .animation(.spring(duration: 0.4), value: notifications.toasts)
    }
}

private struct ToastView: View {
    let toast: AppToast
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: icon).foregroundStyle(iconColor)
            VStack(alignment: .leading, spacing: 2) {
                Text(toast.title).font(.subheadline.bold())
                if let message = toast.message { Text(message).font(.caption).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 8)
            Button(action: onClose) { Image(systemName: "xmark").font(.caption2) }
                .buttonStyle(.plain)
                .keyboardShortcut(.cancelAction)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
        .frame(maxWidth: 420)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Notification: \(toast.title)")
    }

    private var icon: String {
        switch toast.style {
        case .info: return "info.circle"
        case .success: return "checkmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .error: return "xmark.octagon.fill"
        }
    }
    private var iconColor: Color {
        switch toast.style {
        case .info: return .accentColor
        case .success: return .green
        case .warning: return .orange
        case .error: return .red
        }
    }
}
