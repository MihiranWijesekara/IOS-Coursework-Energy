//
//  ServiceProtocols.swift
//  ios-final-coursework
//
//  Protocol-Oriented Dependency Injection contracts for MVVM ViewModels and Swift Testing.
//

import Foundation
import UIKit

/// User-scoped persistence repository backed by Core Data (`NSPersistentContainer`).
public protocol PersistenceRepositoryProtocol: AnyObject {
    // User
    func findUser(email: String) -> UserRecord?
    func allUsers() -> [UserRecord]
    func userExists(email: String) -> Bool
    func login(email: String, password: String) -> UserRecord?
    func createUser(
        firstName: String,
        lastName: String,
        email: String,
        phone: String?,
        province: String?,
        district: String?,
        town: String?,
        occupants: Int,
        password: String
    ) throws -> UserRecord
    func upsertUserFromCloud(_ user: UserRecord) throws
    func updateUserProfile(_ user: UserRecord) throws
    func updatePassword(email: String, newPassword: String) throws

    // Bills (Strictly scoped to userEmail, sorted chronologically by actualBillingDate descending)
    func fetchBills(for userEmail: String) -> [BillRecord]
    func fetchBill(by id: UUID, userEmail: String) -> BillRecord?
    func findDuplicateBill(for draft: BillExtractionDraft, userEmail: String) -> BillRecord?
    @discardableResult
    func saveReviewedBill(
        from draft: BillExtractionDraft,
        userEmail: String,
        imageData: Data?,
        overwriteDuplicateID: UUID?
    ) throws -> BillRecord
    func updateBill(_ bill: BillRecord) throws
    func deleteBill(id: UUID, userEmail: String) throws

    // Appliances (Strictly scoped to userEmail)
    func fetchAppliances(for userEmail: String) -> [ApplianceRecord]
    func fetchAppliance(by id: UUID, userEmail: String) -> ApplianceRecord?
    @discardableResult
    func saveAppliance(_ appliance: ApplianceRecord) throws -> ApplianceRecord
    func deleteAppliance(id: UUID, userEmail: String) throws
    @discardableResult
    func seedDefaultAppliances(for userEmail: String) throws -> [ApplianceRecord]

    // Savings Scenarios (Strictly scoped to userEmail)
    func fetchScenarios(for userEmail: String) -> [SavingsScenarioRecord]
    @discardableResult
    func saveScenario(_ scenario: SavingsScenarioRecord) throws -> SavingsScenarioRecord
    func deleteScenario(id: UUID, userEmail: String) throws

    // Predictions (Strictly scoped to userEmail)
    func fetchPredictions(for userEmail: String) -> [PredictionRecord]
    func savePrediction(_ prediction: PredictionRecord) throws

    // Notifications (Strictly scoped to userEmail)
    func fetchNotifications(for userEmail: String) -> [NotificationItemRecord]
    func saveNotification(_ notification: NotificationItemRecord) throws
    func markAllNotificationsRead(for userEmail: String) throws

    // Weather Cache (Strictly scoped to userEmail)
    func fetchLatestWeather(for userEmail: String) -> WeatherCacheRecord?
    func saveWeatherCache(_ weather: WeatherCacheRecord) throws

    // Reset
    func resetAllData() throws
}

public protocol BillOCRServiceProtocol: Sendable {
    func extractBillData(from image: UIImage) async throws -> BillExtractionDraft
    func extractBillData(fromPDF url: URL) async throws -> (UIImage, BillExtractionDraft)
    func parseRecognizedText(_ text: String) -> BillExtractionDraft
}

public protocol EnergyPredictionProtocol: Sendable {
    func predictNextMonth(
        bills: [BillRecord],
        appliances: [ApplianceRecord],
        user: UserRecord?,
        temperatureC: Double?,
        humidityPercent: Double?,
        occupants: Int
    ) async -> EnergyPrediction?
}

@MainActor
public protocol WeatherServiceProtocol: AnyObject {
    var currentTemperature: Double { get }
    var currentHumidity: Double { get }
    var conditionDescription: String { get }
    var weatherIconName: String { get }
    var hourlyForecast: [(time: String, temp: Int, icon: String)] { get }
    var acLoadImpactPercent: Int { get }
    var tomorrowMaxTemperature: Double? { get }
    var isLoading: Bool { get }
    var lastError: String? { get }
    func fetchCoordinates(for town: String) async throws -> (lat: Double, lon: Double, displayName: String)
    func fetchWeather(latitude: Double, longitude: Double) async throws -> OpenMeteoResponse
    func fetchWeather(forTown town: String) async
}

@MainActor
public protocol LocationServiceProtocol: AnyObject {
    var detectedTown: String? { get }
    var detectedDistrict: String? { get }
    var isLocating: Bool { get }
    var locationError: String? { get }
    func requestCurrentTown() async -> String?
}

public protocol CloudSyncProtocol: Sendable {
    func signUp(email: String, password: String) async throws -> String
    func signIn(email: String, password: String) async throws -> String
    func sendPasswordReset(email: String) async throws
    func syncUserProfile(user: UserRecord) async throws
    func syncBill(bill: BillRecord) async throws
    func syncAppliance(appliance: ApplianceRecord, userEmail: String) async throws
    func fetchUserProfile(email: String) async throws -> UserRecord?
    func fetchBills(userEmail: String) async throws -> [BillRecord]
    func fetchAppliances(userEmail: String) async throws -> [ApplianceRecord]
}

public protocol NotificationServiceProtocol: Sendable {
    func configure()
    func requestAuthorization(completion: ((Bool) -> Void)?)
    func scheduleNotification(title: String, body: String, identifier: String)
    func notifyBillSaved(billingMonth: String, totalKWh: String)
    func scheduleDueDateReminder(bill: BillRecord)
}

@MainActor
public protocol BiometricAuthProtocol: AnyObject {
    var biometryTypeName: String { get }
    var biometryIconName: String { get }
    func canUseBiometrics() -> Bool
    func authenticateWithBiometrics(completion: @escaping (Bool) -> Void)
}
