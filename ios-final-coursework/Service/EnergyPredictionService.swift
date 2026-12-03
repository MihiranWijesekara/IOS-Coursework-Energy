//
//  EnergyPredictionService.swift
//  ios-final-coursework
//
//  Next-month kWh / bill prediction using on-device Core ML (EnergyBillPredictor.mlmodel)
//  and Sri Lankan CEB progressive domestic tariff calculation.
//

import Foundation
import CoreML

public struct EnergyPrediction: Equatable, Sendable {
    public let predictedKWh: Double
    public let predictedCost: Double
    public let currency: String
    public let usedCoreML: Bool
    public let billsAnalyzed: Int
    public let historicalAvgKWh: Double
    public let calibratedApplianceCount: Int
    public let applianceMonthlyKWh: Double
    public let temperatureC: Double
    public let humidityPercent: Double
    public let occupants: Int
    public let coolingLoadImpactPercent: Double
    public let effectiveRatePerKWh: Double
}

public final class EnergyPredictionService: EnergyPredictionProtocol, @unchecked Sendable {
    public static let shared = EnergyPredictionService()
    public var lastModelError: String?

    private init() {}

    private lazy var coreMLModel: MLModel? = {
        let candidateNames = ["EnergyBillPredictor", "EnergyBillPredictor 1", "EnergyBillPredictor_1"]
        for name in candidateNames {
            if let compiledURL = Bundle.main.url(forResource: name, withExtension: "mlmodelc"),
               let model = try? MLModel(contentsOf: compiledURL) {
                return model
            }
        }
        for name in candidateNames {
            if let sourceURL = Bundle.main.url(forResource: name, withExtension: "mlmodel"),
               let compiledURL = try? MLModel.compileModel(at: sourceURL),
               let model = try? MLModel(contentsOf: compiledURL) {
                return model
            }
        }
        return nil
    }()

    private static let featureNames = ["historicalAvgKWh", "applianceMonthlyKWh", "temperatureC", "humidityPercent", "occupants"]

    nonisolated private func coreMLPredict(_ f: [Double]) -> (value: Double?, error: String?) {
        guard let model = coreMLModel else {
            return (nil, "Core ML model 'EnergyBillPredictor' is not loaded or bundled.")
        }
        let inputDescriptions = model.modelDescription.inputDescriptionsByName
        var input: [String: MLFeatureValue] = [:]
        for (i, name) in Self.featureNames.enumerated() {
            if inputDescriptions[name]?.type == .int64 {
                input[name] = MLFeatureValue(int64: Int64(f[i].rounded()))
            } else {
                input[name] = MLFeatureValue(double: f[i])
            }
        }
        do {
            let provider = try MLDictionaryFeatureProvider(dictionary: input)
            let output = try model.prediction(from: provider)
            guard let outValue = output.featureValue(for: "nextMonthKWh") else {
                return (nil, "Output feature 'nextMonthKWh' missing from model prediction.")
            }
            let value = outValue.type == .int64 ? Double(outValue.int64Value) : outValue.doubleValue
            guard value.isFinite, value > 0 else {
                return (nil, "Model output was non-finite or non-positive: \(value)")
            }
            return (value, nil)
        } catch {
            return (nil, "Core ML prediction error: \(error.localizedDescription)")
        }
    }

    /// Sri Lankan CEB domestic tiered tariff estimation (Domestic Purpose D-1/D-2).
    public static func estimateCEBDomesticCost(kwh: Double) -> Double {
        CEBTariffCalculator.estimateDomesticCost(kwh: kwh)
    }

    /// Asynchronous off-main-actor Core ML prediction.
    public func predictNextMonth(
        bills: [BillRecord],
        appliances: [ApplianceRecord] = [],
        user: UserRecord? = nil,
        temperatureC: Double? = 31.0,
        humidityPercent: Double? = 75.0,
        occupants: Int = 3
    ) async -> EnergyPrediction? {
        await Task.detached(priority: .userInitiated) { [weak self] in
            self?.predictNextMonthSync(
                bills: bills,
                appliances: appliances,
                user: user,
                temperatureC: temperatureC,
                humidityPercent: humidityPercent,
                occupants: occupants
            )
        }.value
    }

    /// Synchronous helper for WidgetKit / background contexts.
    public func predictNextMonthSync(
        bills: [BillRecord],
        appliances: [ApplianceRecord] = [],
        user: UserRecord? = nil,
        temperatureC: Double? = 31.0,
        humidityPercent: Double? = 75.0,
        occupants: Int = 3
    ) -> EnergyPrediction? {
        guard !bills.isEmpty else { return nil }

        let resolvedOccupants = max(1, user?.occupants ?? occupants)
        let sorted = bills.sorted { $0.actualBillingDate > $1.actualBillingDate }
        guard let latest = sorted.first else { return nil }

        let temp = temperatureC ?? 31.0
        let hum = humidityPercent ?? 75.0
        let historicalAvg = bills.map(\.totalKWh).reduce(0, +) / Double(bills.count)
        let applianceKWh = appliances.map(\.estimatedMonthlyKwh).reduce(0, +)
        let features = [historicalAvg, applianceKWh, temp, hum, Double(resolvedOccupants)]

        let mlResult = coreMLPredict(features)
        lastModelError = mlResult.error

        let usedCoreML: Bool
        let kwh: Double
        if let mlVal = mlResult.value {
            kwh = max(1.0, mlVal)
            usedCoreML = true
        } else {
            // Deterministic weighted fallback when Core ML model isn't available in test host
            let tempFactor = 1.0 + max(0.0, temp - 26.0) * 0.015
            let occFactor = 1.0 + Double(max(0, resolvedOccupants - 3)) * 0.04
            let base = applianceKWh > 0 ? (historicalAvg * 0.7 + applianceKWh * 0.3) : historicalAvg
            kwh = max(1.0, base * tempFactor * occFactor)
            usedCoreML = false
        }

        let billAmount = latest.effectiveMonthlyAmount
        let userEffectiveRate = latest.totalKWh > 0 ? (billAmount / latest.totalKWh) : 0.0
        let raw = latest.currency.uppercased()
        let isLKR = (raw != "USD" && raw != "$")
        let currency = isLKR ? "Rs." : "$"

        let predictedCost: Double
        let effectiveRate: Double
        if isLKR {
            let cebEstimatedCost = Self.estimateCEBDomesticCost(kwh: kwh)
            if userEffectiveRate > 5.0 {
                let userBasedCost = kwh * userEffectiveRate
                predictedCost = (cebEstimatedCost * 0.6) + (userBasedCost * 0.4)
                effectiveRate = kwh > 0 ? (predictedCost / kwh) : userEffectiveRate
            } else {
                predictedCost = cebEstimatedCost
                effectiveRate = kwh > 0 ? (predictedCost / kwh) : 25.0
            }
        } else {
            effectiveRate = userEffectiveRate > 0 ? userEffectiveRate : 0.22
            predictedCost = kwh * effectiveRate
        }

        let tempExcess = max(0.0, temp - 24.0)
        let humidityExcess = max(0.0, hum - 60.0)
        let cooling = min(40.0, max(0.0, tempExcess * 3.5 + humidityExcess * 0.2))

        return EnergyPrediction(
            predictedKWh: kwh,
            predictedCost: predictedCost,
            currency: currency,
            usedCoreML: usedCoreML,
            billsAnalyzed: bills.count,
            historicalAvgKWh: historicalAvg,
            calibratedApplianceCount: appliances.count,
            applianceMonthlyKWh: applianceKWh,
            temperatureC: temp,
            humidityPercent: hum,
            occupants: resolvedOccupants,
            coolingLoadImpactPercent: cooling,
            effectiveRatePerKWh: effectiveRate
        )
    }
}
