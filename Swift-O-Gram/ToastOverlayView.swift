//
//  ToastOverlayView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI

struct ToastOverlayView: View {
    @ObservedObject var notifications: AppNotifications
    
    var body: some View {
        ZStack {
            ForEach(notifications.messages) { message in
                ToastView(message: message) {
                    notifications.dismiss(id: message.id)
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(Double(notifications.messages.firstIndex(where: { $0.id == message.id }) ?? 0))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, 50)
        .animation(.spring(), value: notifications.messages.count)
    }
}

struct ToastView: View {
    let message: AppNotifications.NotificationMessage
    let onTap: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(message.title)
                    .font(.headline)
                    .foregroundColor(.white)
                Text(message.message)
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.9))
            }
            
            Spacer()
            
            Button(action: onTap) {
                Image(systemName: "xmark")
                    .foregroundColor(.white)
                    .font(.caption)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding()
        .background(backgroundView)
        .cornerRadius(8)
        .shadow(radius: 4)
        .padding(.horizontal)
        .onTapGesture(perform: onTap)
    }
    
    private var backgroundView: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(colorForMessageType(message.type))
    }
    
    private func colorForMessageType(_ type: AppNotifications.NotificationType) -> Color {
        switch type {
        case .info:
            return Color.blue
        case .success:
            return Color.green
        case .warning:
            return Color.orange
        case .error:
            return Color.red
        }
    }
}

#Preview {
    ZStack {
        Color.gray.opacity(0.1)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        
        ToastOverlayView(notifications: AppNotifications())
    }
}