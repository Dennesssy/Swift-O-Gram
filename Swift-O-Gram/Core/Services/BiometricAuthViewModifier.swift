//
//  BiometricAuthViewModifier.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 8/23/25.
//

import SwiftUI
import LocalAuthentication

/// A view modifier that adds biometric authentication capability to any view
struct BiometricAuthViewModifier: ViewModifier {
    let reason: String
    let onAuthentication: (Bool) -> Void
    
    @State private var isAuthenticating = false
    @State private var showAlert = false
    @State private var alertMessage = ""
    
    private let keychainService = KeychainService.shared
    
    func body(content: Content) -> some View {
        content
            .alert("Authentication Required", isPresented: $showAlert) {
                Button("OK") { }
            } message: {
                Text(alertMessage)
            }
            .task {
                await authenticate()
            }
    }
    
    private func authenticate() async {
        // Check if biometric authentication is available and enabled
        guard keychainService.isBiometricAuthenticationAvailable() else {
            // If biometrics aren't available, proceed without authentication
            onAuthentication(true)
            return
        }
        
        isAuthenticating = true
        
        keychainService.authenticateWithBiometrics(reason: reason) { success in
            isAuthenticating = false
            
            if success {
                onAuthentication(true)
            } else {
                alertMessage = "Biometric authentication failed. Please try again."
                showAlert = true
                onAuthentication(false)
            }
        }
    }
}

extension View {
    /// Adds biometric authentication to the view
    /// - Parameters:
    ///   - reason: The reason for authentication (shown to the user)
    ///   - onAuthentication: Called when authentication succeeds or fails
    /// - Returns: A view with biometric authentication
    func biometricAuthentication(reason: String, onAuthentication: @escaping (Bool) -> Void) -> some View {
        self.modifier(BiometricAuthViewModifier(reason: reason, onAuthentication: onAuthentication))
    }
}