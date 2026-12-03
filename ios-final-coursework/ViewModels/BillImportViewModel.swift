//
//  BillImportViewModel.swift
//  ios-final-coursework
//
//  Coordinates Vision OCR extraction, duplicate checking, Core Data saving,
//  due-date calendar notifications, Firestore sync, and WidgetKit updates.
//

import Foundation
import Observation
import UIKit

@Observable
@MainActor
public final class BillImportViewModel {
    private let repository: PersistenceRepositoryProtocol
    private let ocrService: BillOCRServiceProtocol
    private let cloudSync: CloudSyncProtocol
    private let notificationService: NotificationServiceProtocol

    public var isProcessing: Bool = false
    public var errorMessage: String = ""

    public init(
        repository: PersistenceRepositoryProtocol = CoreDataPersistenceRepository.shared,
        ocrService: BillOCRServiceProtocol = BillTextRecognitionService.shared,
        cloudSync: CloudSyncProtocol = FirebaseRESTService.shared,
        notificationService: NotificationServiceProtocol = NotificationManager.shared
    ) {
        self.repository = repository
        self.ocrService = ocrService
        self.cloudSync = cloudSync
        self.notificationService = notificationService
    }

    public func processImage(_ image: UIImage, navState: AppNavigationState) async -> Bool {
        isProcessing = true
        errorMessage = ""
        navState.selectedBillImage = image

        do {
            let draft = try await ocrService.extractBillData(from: image)
            let parsed = ExtractedBillData(from: draft)
            navState.currentBillDraft = draft
            navState.latestExtractedBill = parsed
            navState.extractedBillData = parsed
            isProcessing = false

            if draft.rawExtractedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                navState.lastOCRWarningMessage = "No readable text was detected in the selected image."
                return false
            }
            return true
        } catch {
            isProcessing = false
            errorMessage = error.localizedDescription
            navState.lastOCRWarningMessage = error.localizedDescription
            return false
        }
    }

    public func processPDF(url: URL, navState: AppNavigationState) async -> Bool {
        isProcessing = true
        errorMessage = ""

        do {
            let (rendered, draft) = try await ocrService.extractBillData(fromPDF: url)
            let parsed = ExtractedBillData(from: draft)
            navState.selectedBillImage = rendered
            navState.currentBillDraft = draft
            navState.latestExtractedBill = parsed
            navState.extractedBillData = parsed
            isProcessing = false
            return true
        } catch {
            isProcessing = false
            errorMessage = error.localizedDescription
            navState.lastOCRWarningMessage = error.localizedDescription
            return false
        }
    }

    public func findDuplicate(draft: BillExtractionDraft, userEmail: String) -> BillRecord? {
        repository.findDuplicateBill(for: draft, userEmail: userEmail)
    }

    @discardableResult
    public func saveBill(
        draft: BillExtractionDraft,
        userEmail: String,
        imageData: Data?,
        overwriteID: UUID? = nil
    ) async throws -> BillRecord {
        let saved = try repository.saveReviewedBill(
            from: draft,
            userEmail: userEmail,
            imageData: imageData,
            overwriteDuplicateID: overwriteID
        )

        notificationService.notifyBillSaved(
            billingMonth: saved.billingMonth,
            totalKWh: String(format: "%.0f", saved.totalKWh)
        )
        notificationService.scheduleDueDateReminder(bill: saved)

        // Save in-app notification record
        let notif = NotificationItemRecord(
            userEmail: userEmail,
            title: "Bill Saved · \(saved.billingMonth)",
            message: "Saved \(String(format: "%.0f", saved.totalKWh)) kWh (\(saved.currencySymbol) \(String(format: "%.2f", saved.totalAmount))). Forecast updated.",
            category: "bill"
        )
        try? repository.saveNotification(notif)

        // Sync WidgetKit snapshot
        let allBills = repository.fetchBills(for: userEmail)
        let allApps = repository.fetchAppliances(for: userEmail)
        let user = repository.findUser(email: userEmail)
        WidgetDataStore.shared.syncFrom(
            bills: allBills,
            appliances: allApps,
            user: user,
            temperatureC: WeatherService.shared.currentTemperature,
            humidityPercent: WeatherService.shared.currentHumidity
        )

        // Sync to Firestore in background
        Task {
            try? await cloudSync.syncBill(bill: saved)
        }

        return saved
    }
}
