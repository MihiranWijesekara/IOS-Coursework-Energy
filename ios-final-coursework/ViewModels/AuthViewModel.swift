//
//  AuthViewModel.swift
//  ios-final-coursework
//
//  Handles registration, sign-in, bidirectional Firestore restore,
//  Keychain passcode/token security, and biometric unlock.
//

import Foundation
import Observation

@Observable
@MainActor
public final class AuthViewModel {
    private let repository: PersistenceRepositoryProtocol
    private let cloudSync: CloudSyncProtocol
    private let keychain: KeychainServiceProtocol
    private let authService: BiometricAuthProtocol

    public var isBusy: Bool = false
    public var alertMessage: String = ""
    public var showAlert: Bool = false

    public init(
        repository: PersistenceRepositoryProtocol = CoreDataPersistenceRepository.shared,
        cloudSync: CloudSyncProtocol = FirebaseRESTService.shared,
        keychain: KeychainServiceProtocol = KeychainService.shared,
        authService: BiometricAuthProtocol? = nil
    ) {
        self.repository = repository
        self.cloudSync = cloudSync
        self.keychain = keychain
        self.authService = authService ?? AuthenticationService()
    }

    public static func isValidEmail(_ email: String) -> Bool {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let pattern = #"^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$"#
        return trimmed.range(of: pattern, options: .regularExpression) != nil
    }

    public func hydrateSession(user: UserRecord, into navState: AppNavigationState) {
        navState.firstName = user.firstName
        navState.lastName = user.lastName
        navState.email = user.email
        navState.phone = user.phone ?? ""
        navState.province = user.province ?? navState.province
        navState.district = user.district ?? navState.district
        navState.town = user.town ?? navState.town
        navState.occupants = max(1, user.occupants)
        try? keychain.saveString(user.email, forKey: KeychainService.KeychainKey.activeUserEmail)
    }

    public func registerAccount(
        firstName: String,
        lastName: String,
        email: String,
        phone: String,
        province: String,
        district: String,
        town: String,
        occupants: Int,
        password: String,
        confirmPassword: String,
        passcodeInput: String,
        navState: AppNavigationState
    ) async -> Bool {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let trimmedFirst = firstName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedLast = lastName.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedFirst.isEmpty, !trimmedLast.isEmpty, !trimmedEmail.isEmpty else {
            alertMessage = "Please fill in your first name, last name, and email."
            showAlert = true
            return false
        }
        guard Self.isValidEmail(trimmedEmail) else {
            alertMessage = "Please enter a valid email address (e.g. name@example.com)."
            showAlert = true
            return false
        }
        guard password.count >= 8 else {
            alertMessage = "Password must be at least 8 characters long."
            showAlert = true
            return false
        }
        guard password == confirmPassword else {
            alertMessage = "Passwords do not match. Please re-enter them."
            showAlert = true
            return false
        }
        if !passcodeInput.isEmpty && !(4...6).contains(passcodeInput.count) {
            alertMessage = "Passcode must be 4 to 6 digits, or leave it blank to use 123456."
            showAlert = true
            return false
        }
        if repository.userExists(email: trimmedEmail) {
            alertMessage = "An account with this email already exists."
            showAlert = true
            return false
        }

        isBusy = true
        defer { isBusy = false }

        do {
            let savedUser = try repository.createUser(
                firstName: trimmedFirst,
                lastName: trimmedLast,
                email: trimmedEmail,
                phone: phone.trimmedNilIfEmpty,
                province: province.trimmedNilIfEmpty,
                district: district.trimmedNilIfEmpty,
                town: town.trimmedNilIfEmpty,
                occupants: occupants,
                password: password
            )
            try? keychain.savePasscode(passcodeInput.isEmpty ? "123456" : passcodeInput)
            _ = try? repository.seedDefaultAppliances(for: savedUser.email)

            hydrateSession(user: savedUser, into: navState)
            navState.isAuthenticated = true

            // Sync to Firebase Auth & Firestore
            try? await cloudSync.signUp(email: trimmedEmail, password: password)
            try? await cloudSync.syncUserProfile(user: savedUser)

            return true
        } catch {
            alertMessage = "Unable to save the account: \(error.localizedDescription)"
            showAlert = true
            return false
        }
    }

    public func signIn(email: String, password: String, navState: AppNavigationState) async -> Bool {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmedEmail.isEmpty, !password.isEmpty else {
            alertMessage = "Please enter your email and password."
            showAlert = true
            return false
        }

        isBusy = true
        defer { isBusy = false }

        if let localUser = repository.login(email: trimmedEmail, password: password) {
            hydrateSession(user: localUser, into: navState)
            navState.isAuthenticated = true
            _ = try? await cloudSync.signIn(email: trimmedEmail, password: password)
            return true
        }

        // Fallback: authenticate against Firebase Auth and restore profile/bills/appliances via GET
        do {
            _ = try await cloudSync.signIn(email: trimmedEmail, password: password)
            let cloudProfile = try await cloudSync.fetchUserProfile(email: trimmedEmail)
            let restored = UserRecord(
                firstName: cloudProfile?.firstName ?? "EnergyLens",
                lastName: cloudProfile?.lastName ?? "User",
                email: trimmedEmail,
                phone: cloudProfile?.phone,
                province: cloudProfile?.province ?? "Western",
                district: cloudProfile?.district ?? "Colombo",
                town: cloudProfile?.town ?? "Colombo",
                occupants: cloudProfile?.occupants ?? 3,
                passwordHash: CoreDataPersistenceRepository.hashPassword(password)
            )
            try repository.upsertUserFromCloud(restored)

            // Restore cloud bills & appliances into Core Data
            if let cloudBills = try? await cloudSync.fetchBills(userEmail: trimmedEmail) {
                for bill in cloudBills {
                    var draft = bill.toDraft()
                    draft.existingBillID = bill.id
                    _ = try? repository.saveReviewedBill(from: draft, userEmail: trimmedEmail, imageData: nil, overwriteDuplicateID: bill.id)
                }
            }
            if let cloudApps = try? await cloudSync.fetchAppliances(userEmail: trimmedEmail) {
                for app in cloudApps {
                    _ = try? repository.saveAppliance(app)
                }
            }

            hydrateSession(user: restored, into: navState)
            navState.isAuthenticated = true
            return true
        } catch {
            alertMessage = "Invalid email or password. Please try again."
            showAlert = true
            return false
        }
    }

    public func sendPasswordReset(email: String) async {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard Self.isValidEmail(trimmedEmail) else {
            alertMessage = "Enter your account email above to receive a password reset link."
            showAlert = true
            return
        }
        isBusy = true
        defer { isBusy = false }

        do {
            try await cloudSync.sendPasswordReset(email: trimmedEmail)
            alertMessage = "Password reset email sent to \(trimmedEmail)."
            showAlert = true
        } catch {
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }

    public func verifyPasscode(_ passcode: String) -> Bool {
        keychain.verifyPasscode(passcode)
    }

    public func updatePasscode(_ passcode: String) throws {
        try keychain.savePasscode(passcode)
    }
}
