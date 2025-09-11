//
//  UserCredentials.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 8/23/25.
//

import Foundation

/// Model for storing user credentials
struct UserCredentials: Codable {
    let username: String
    let password: String
    let useBiometricAuth: Bool
    let createdAt: Date
    
    init(username: String, password: String, useBiometricAuth: Bool = false) {
        self.username = username
        self.password = password
        self.useBiometricAuth = useBiometricAuth
        self.createdAt = Date()
    }
    
    /// Encodes the credentials to Data for Keychain storage
    func encode() -> Data? {
        return try? JSONEncoder().encode(self)
    }
    
    /// Decodes credentials from Data retrieved from Keychain
    static func decode(from data: Data) -> UserCredentials? {
        return try? JSONDecoder().decode(UserCredentials.self, from: data)
    }
}