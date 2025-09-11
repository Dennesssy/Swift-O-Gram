//
//  KeychainService.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 8/23/25.
//

import Foundation
import Security
import LocalAuthentication

/// A service for securely storing and retrieving credentials using the Keychain
/// with optional biometric authentication
class KeychainService {
    static let shared = KeychainService()
    
    private init() {}
    
    /// Stores data in the Keychain with optional biometric protection
    /// - Parameters:
    ///   - data: The data to store
    ///   - account: The account name (used as key)
    ///   - useBiometrics: Whether to protect with biometrics
    /// - Returns: True if successful, false otherwise
    func storeData(_ data: Data, account: String, useBiometrics: Bool = false) -> Bool {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecValueData as String: data
        ]
        
        // Add biometric protection if requested
        if useBiometrics {
            query[kSecAttrAccessControl as String] = SecAccessControlCreateWithFlags(
                nil,
                kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
                .userPresence,
                nil
            )
        } else {
            query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlocked
        }
        
        // Delete any existing item
        SecItemDelete(query as CFDictionary)
        
        // Add the new item
        let status = SecItemAdd(query as CFDictionary, nil)
        return status == errSecSuccess
    }
    
    /// Retrieves data from the Keychain with optional biometric authentication
    /// - Parameters:
    ///   - account: The account name (used as key)
    ///   - requireBiometrics: Whether biometric authentication is required
    /// - Returns: The stored data, or nil if not found or authentication failed
    func retrieveData(account: String, requireBiometrics: Bool = false) -> Data? {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        // Add biometric requirement if requested
        if requireBiometrics {
            query[kSecAttrAccessControl as String] = SecAccessControlCreateWithFlags(
                nil,
                kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
                .userPresence,
                nil
            )
        }
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        guard status == errSecSuccess else { return nil }
        return result as? Data
    }
    
    /// Deletes data from the Keychain
    /// - Parameter account: The account name (used as key)
    /// - Returns: True if successful, false otherwise
    func deleteData(account: String) -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account
        ]
        
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
    
    /// Checks if biometric authentication is available on the device
    /// - Returns: True if biometric authentication is available
    func isBiometricAuthenticationAvailable() -> Bool {
        let context = LAContext()
        var error: NSError?
        
        // Check if biometric authentication is available
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }
    
    /// Authenticates the user with biometrics
    /// - Parameters:
    ///   - reason: The reason for authentication
    ///   - completion: Completion handler with success boolean
    func authenticateWithBiometrics(reason: String, completion: @escaping (Bool) -> Void) {
        let context = LAContext()
        var error: NSError?
        
        // Check if biometric authentication is available
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            // Fall back to passcode authentication
            guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
                completion(false)
                return
            }
            
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, _ in
                DispatchQueue.main.async {
                    completion(success)
                }
            }
            return
        }
        
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, _ in
            DispatchQueue.main.async {
                completion(success)
            }
        }
    }
}