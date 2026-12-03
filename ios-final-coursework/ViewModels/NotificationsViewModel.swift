//
//  NotificationsViewModel.swift
//  ios-final-coursework
//
//  Manages user-scoped notifications, Mark All as Read state, and live alerts.
//

import Foundation
import Observation

@Observable
@MainActor
public final class NotificationsViewModel {
    private let repository: PersistenceRepositoryProtocol
    private let predictionService: EnergyPredictionProtocol

    public var notifications: [NotificationItemRecord] = []
    public var prediction: EnergyPrediction?
    public var allLiveRead: Bool = false

    public init(
        repository: PersistenceRepositoryProtocol = CoreDataPersistenceRepository.shared,
        predictionService: EnergyPredictionProtocol = EnergyPredictionService.shared
    ) {
        self.repository = repository
        self.predictionService = predictionService
    }

    public func load(userEmail: String, temperatureC: Double, humidityPercent: Double, fallbackOccupants: Int) async {
        notifications = repository.fetchNotifications(for: userEmail)
        let bills = repository.fetchBills(for: userEmail)
        let appliances = repository.fetchAppliances(for: userEmail)
        let user = repository.findUser(email: userEmail)
        prediction = await predictionService.predictNextMonth(
            bills: bills,
            appliances: appliances,
            user: user,
            temperatureC: temperatureC,
            humidityPercent: humidityPercent,
            occupants: user?.occupants ?? fallbackOccupants
        )
    }

    public func markAllAsRead(userEmail: String) {
        allLiveRead = true
        try? repository.markAllNotificationsRead(for: userEmail)
        notifications = repository.fetchNotifications(for: userEmail)
    }
}
