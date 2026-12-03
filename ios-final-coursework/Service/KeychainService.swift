//
//  KeychainService.swift
//  ios-final-coursework
//
//  Secure Keychain storage for user passcode hash, Firebase tokens, and session credentials.
//

import Foundation
import Security
import CryptoKit

/// Protocol abstracting secure credential storage for dependency injection and testing.
public protocol KeychainServiceProtocol: Sendable {
    func saveString(_ value: String, forKey key: String) throws
    func loadString(forKey key: String) -> String?
    func deleteValue(forKey key: String)
    func savePasscode(_ passcode: String) throws
    func verifyPasscode(_ passcode: String) -> Bool
    func hasPasscode() -> Bool
    func clearAllSessionCredentials()
}

/// Keychain wrapper using `kSecClassGenericPassword` with `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`.
public final class KeychainService: KeychainServiceProtocol, @unchecked Sendable {
    public static let shared = KeychainService()

    public enum KeychainKey {
        public static let passcodeHash = "energylens.passcode.hash"
        public static let firebaseIDToken = "energylens.firebase.idToken"
        public static let firebaseRefreshToken = "energylens.firebase.refreshToken"
        public static let activeUserEmail = "energylens.session.email"
    }

    private let serviceName: String

    public init(serviceName: String = "Achintha.ios-final-coursework.keychain") {
        self.serviceName = serviceName
    }

    public func saveString(_ value: String, forKey key: String) throws {
        guard let data = value.data(using: .utf8) else { return }
        deleteValue(forKey: key)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw NSError(
                domain: "KeychainService",
                code: Int(status),
                userInfo: [NSLocalizedDescriptionKey: "Keychain save failed with status \(status)"]
            )
        }
    }

    public func loadString(forKey key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: key,
            kSecReturnData as String: kCFBooleanTrue as Any,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let string = String(data: data, encoding: .utf8) else {
            return nil
        }
        return string
    }

    public func deleteValue(forKey key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
    }

    /// Hashes a numeric PIN with SHA-256 and a static app salt before storing in Keychain.
    public func savePasscode(_ passcode: String) throws {
        let hashed = Self.hashPasscode(passcode)
        try saveString(hashed, forKey: KeychainKey.passcodeHash)
    }

    /// Verifies a candidate passcode against the stored Keychain hash (falls back to "123456" if none set yet).
    public func verifyPasscode(_ passcode: String) -> Bool {
        let candidateHash = Self.hashPasscode(passcode)
        if let storedHash = loadString(forKey: KeychainKey.passcodeHash) {
            return candidateHash == storedHash
        }
        return passcode == "123456"
    }

    public func hasPasscode() -> Bool {
        loadString(forKey: KeychainKey.passcodeHash) != nil
    }

    public func clearAllSessionCredentials() {
        deleteValue(forKey: KeychainKey.passcodeHash)
        deleteValue(forKey: KeychainKey.firebaseIDToken)
        deleteValue(forKey: KeychainKey.firebaseRefreshToken)
        deleteValue(forKey: KeychainKey.activeUserEmail)
    }

    public static func hashPasscode(_ passcode: String) -> String {
        let salted = "EnergyLens::PIN::\(passcode)"
        let digest = SHA256.hash(data: Data(salted.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
