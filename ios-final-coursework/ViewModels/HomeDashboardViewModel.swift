//
//  HomeDashboardViewModel.swift
//  ios-final-coursework
//
//  Manages user-scoped bills, appliances, asynchronous Core ML predictions,
//  live Open-Meteo weather with CoreData offline cache, and WidgetKit snapshots.
//

import Foundation
import Observation

@Observable
@MainActor
public final class HomeDashboardViewModel {
    private let repository: PersistenceRepositoryProtocol
    private let predictionService: EnergyPredictionProtocol
    private let weatherService: WeatherServiceProtocol

    public var bills: [BillRecord] = []
    public var appliances: [ApplianceRecord] = []
    public var currentUser: UserRecord?
    public var prediction: EnergyPrediction?

    public var weatherTemp: Double? = 31.0
    public var weatherCondition: String = "Sunny & Clear"
    public var weatherIcon: String = "sun.max.fill"
    public var weatherAdvice: String = "High cooling demand"
    public var isLoadingWeather: Bool = false
    public var weatherFetchFailed: Bool = false

    public init(
        repository: PersistenceRepositoryProtocol = CoreDataPersistenceRepository.shared,
        predictionService: EnergyPredictionProtocol = EnergyPredictionService.shared,
        weatherService: WeatherServiceProtocol? = nil
    ) {
        self.repository = repository
        self.predictionService = predictionService
        self.weatherService = weatherService ?? WeatherService.shared
    }

    public var hasAnyBill: Bool { !bills.isEmpty }

    public var latestBillData: (headerMonth: String, kwh: Double, amountText: String, comparisonText: String) {
        guard let latest = bills.first else {
            return ("THIS MONTH", 0, "No bill yet", "Import a bill to see your usage")
        }
        let header = "THIS MONTH · \(latest.billingMonth.isEmpty ? "CURRENT" : latest.billingMonth.uppercased())"
        let amount = "\(latest.currencySymbol) \(String(format: "%.2f", latest.effectiveMonthlyAmount))"
        var comparison = "First saved bill"
        if bills.count > 1 {
            let previous = bills[1]
            if previous.totalKWh > 0 {
                let pct = (latest.totalKWh - previous.totalKWh) / previous.totalKWh * 100
                let arrow = pct >= 0 ? "↑" : "↓"
                comparison = "\(arrow) \(String(format: "%.1f", abs(pct)))% vs \(previous.billingMonth) · \(String(format: "%.0f", previous.totalKWh)) kWh"
            }
        }
        return (header, latest.totalKWh, amount, comparison)
    }

    public func refreshData(userEmail: String, fallbackOccupants: Int) async {
        bills = repository.fetchBills(for: userEmail)
        appliances = repository.fetchAppliances(for: userEmail)
        currentUser = repository.findUser(email: userEmail)

        let occ = currentUser?.occupants ?? fallbackOccupants
        prediction = await predictionService.predictNextMonth(
            bills: bills,
            appliances: appliances,
            user: currentUser,
            temperatureC: weatherTemp ?? weatherService.currentTemperature,
            humidityPercent: weatherService.currentHumidity,
            occupants: occ
        )

        if let pred = prediction {
            let record = PredictionRecord(
                userEmail: userEmail,
                predictedKwh: pred.predictedKWh,
                predictedBill: pred.predictedCost,
                usedCoreML: pred.usedCoreML
            )
            try? repository.savePrediction(record)
        }

        WidgetDataStore.shared.syncFrom(
            bills: bills,
            appliances: appliances,
            user: currentUser,
            temperatureC: weatherTemp ?? weatherService.currentTemperature,
            humidityPercent: weatherService.currentHumidity
        )
    }

    public func loadLiveWeather(town: String, userEmail: String) async {
        let targetTown = town.isEmpty ? "Colombo" : town
        isLoadingWeather = true
        weatherFetchFailed = false

        do {
            let coords = try await weatherService.fetchCoordinates(for: targetTown)
            let forecast = try await weatherService.fetchWeather(latitude: coords.lat, longitude: coords.lon)

            if let current = forecast.current {
                weatherTemp = current.temperature2m
                let mapped = WeatherService.mapWeatherCode(current.weatherCode, temperature: current.temperature2m)
                weatherCondition = mapped.condition
                weatherIcon = mapped.icon
                weatherAdvice = mapped.advice

                let cache = WeatherCacheRecord(
                    userEmail: userEmail,
                    town: targetTown,
                    date: Date(),
                    highTemp: current.temperature2m,
                    lowTemp: current.temperature2m - 4.0,
                    humidity: current.relativeHumidity2m ?? 75.0,
                    condition: weatherCondition,
                    precipProb: Double(forecast.daily?.precipitationProbabilityMax?.first ?? 10)
                )
                try? repository.saveWeatherCache(cache)
                await refreshData(userEmail: userEmail, fallbackOccupants: currentUser?.occupants ?? 3)
            }
        } catch {
            weatherFetchFailed = true
            if let cached = repository.fetchLatestWeather(for: userEmail) {
                weatherTemp = cached.highTemp
                weatherCondition = cached.condition ?? "Cached"
            }
        }
        isLoadingWeather = false
    }
}
