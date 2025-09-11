//
//  AuthenticationPreferencesPane.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 8/23/25.
//

import SwiftUI
import LocalAuthentication

struct AuthenticationPreferencesPane: View {
    @State private var username: String = ""
    @State private var password: String = ""
    @State private var useBiometricAuth: Bool = false
    @State private var isBiometricAvailable: Bool = false
    @State private var statusMessage: String = ""
    @State private var isLoggedIn: Bool = false
    
    private let keychainService = KeychainService.shared
    
    var body: some View {
        Form {
            Section("Login Credentials") {
                Text("Your login credentials will be securely stored in the Keychain.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                
                TextField("Username", text: $username)
                
                SecureField("Password", text: $password)
                
                HStack {
                    Spacer()
                    if isLoggedIn {
                        Label("Logged in", systemImage: "checkmark.seal.fill")
                            .foregroundColor(.green)
                    } else {
                        Label("Not logged in", systemImage: "xmark.seal")
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            Section("Biometric Authentication") {
                Toggle("Use biometric authentication", isOn: $useBiometricAuth)
                    .disabled(!isBiometricAvailable)
                
                if !isBiometricAvailable {
                    Text("Biometric authentication is not available on this device.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            
            Section {
                HStack {
                    Button("Save Credentials") {
                        saveCredentials()
                    }
                    .disabled(username.isEmpty || password.isEmpty)
                    
                    Button("Login") {
                        login()
                    }
                    .disabled(username.isEmpty || password.isEmpty)
                    
                    Button("Logout") {
                        logout()
                    }
                    
                    Spacer()
                    
                    Text(statusMessage)
                        .foregroundColor(.secondary)
                }
            }
        }
        .onAppear {
            loadSavedCredentials()
            checkBiometricAvailability()
        }
        .padding()
    }
    
    private func checkBiometricAvailability() {
        isBiometricAvailable = keychainService.isBiometricAuthenticationAvailable()
    }
    
    private func saveCredentials() {
        let credentials = UserCredentials(
            username: username,
            password: password,
            useBiometricAuth: useBiometricAuth
        )
        
        guard let encodedData = credentials.encode() else {
            statusMessage = "Failed to encode credentials"
            return
        }
        
        if keychainService.storeData(encodedData, account: "swiftogram_login", useBiometrics: useBiometricAuth) {
            statusMessage = "Credentials saved successfully"
        } else {
            statusMessage = "Failed to save credentials"
        }
    }
    
    private func loadSavedCredentials() {
        guard let data = keychainService.retrieveData(account: "swiftogram_login") else {
            return
        }
        
        guard let credentials = UserCredentials.decode(from: data) else {
            return
        }
        
        username = credentials.username
        password = credentials.password
        useBiometricAuth = credentials.useBiometricAuth
        isLoggedIn = true
    }
    
    private func login() {
        // In a real app, you would authenticate with a server here
        // For this demo, we'll just check if we have saved credentials
        
        if !username.isEmpty && !password.isEmpty {
            isLoggedIn = true
            statusMessage = "Login successful"
            
            // Save credentials if they're not already saved
            if keychainService.retrieveData(account: "swiftogram_login") == nil {
                saveCredentials()
            }
        } else {
            statusMessage = "Please enter username and password"
        }
    }
    
    private func logout() {
        username = ""
        password = ""
        isLoggedIn = false
        statusMessage = "Logged out"
        
        // Remove from Keychain
        keychainService.deleteData(account: "swiftogram_login")
    }
}

struct AuthenticationPreferencesPane_Previews: PreviewProvider {
    static var previews: some View {
        AuthenticationPreferencesPane()
            .frame(width: 500)
    }
}