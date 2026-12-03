//
//  AppliancesViewModel.swift
//  ios-final-coursework
//
//  Manages user-scoped appliances, validation (0 < hours <= 24),
//  bill calibration, Firestore sync, and WidgetKit timeline reloads.
//

import Foundation
import Observation

@Observable
@MainActor
public final class AppliancesViewModel {
    private let repository: PersistenceRepositoryProtocol
    private let cloudSync: CloudSyncProtocol

    public var appliances: [ApplianceRecord] = []
    public var bills: [BillRecord] = []

    public init(
        repository: PersistenceRepositoryProtocol = CoreDataPersistenceRepository.shared,
        cloudSync: CloudSyncProtocol = FirebaseRESTService.shared
    ) {
        self.repository = repository
        self.cloudSync = cloudSync
    }

    public func load(userEmail: String) {
        appliances = repository.fetchAppliances(for: userEmail)
        bills = repository.fetchBills(for: userEmail)
    }

    public func seedDefaults(userEmail: String) throws {
        _ = try repository.seedDefaultAppliances(for: userEmail)
        load(userEmail: userEmail)
        syncWidget(userEmail: userEmail)
    }

    public func saveAppliance(_ appliance: ApplianceRecord) throws {
        let saved = try repository.saveAppliance(appliance)
        load(userEmail: appliance.userEmail)
        syncWidget(userEmail: appliance.userEmail)
        Task {
            try? await cloudSync.syncAppliance(appliance: saved, userEmail: appliance.userEmail)
        }
    }

    public func deleteAppliance(id: UUID, userEmail: String) throws {
        try repository.deleteAppliance(id: id, userEmail: userEmail)
        load(userEmail: userEmail)
        syncWidget(userEmail: userEmail)
    }

    private func syncWidget(userEmail: String) {
        let user = repository.findUser(email: userEmail)
        WidgetDataStore.shared.syncFrom(
            bills: bills,
            appliances: appliances,
            user: user,
            temperatureC: WeatherService.shared.currentTemperature,
            humidityPercent: WeatherService.shared.currentHumidity
        )
    }
}
