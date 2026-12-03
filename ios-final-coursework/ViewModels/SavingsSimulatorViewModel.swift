//
//  SavingsSimulatorViewModel.swift
//  ios-final-coursework
//
//  Computes calibrated appliance savings using progressive Sri Lankan CEB
//  D-1/D-2 tariff slabs (marginal delta rather than flat-rate approximation).
//

import Foundation
import Observation

public struct SimulationMetrics: Equatable, Sendable {
    public let kwhDelta: Double      // Positive = saved, Negative = extra kWh
    public let costDelta: Double     // Positive = LKR/USD saved, Negative = extra cost
    public let oldKwh: Double
    public let newKwh: Double
    public let beforeTotalBillKwh: Double
    public let afterTotalBillKwh: Double
    public let beforeBillCost: Double
    public let afterBillCost: Double

    public var isSavings: Bool { kwhDelta >= 0 }
}

@Observable
@MainActor
public final class SavingsSimulatorViewModel {
    private let repository: PersistenceRepositoryProtocol

    public var bills: [BillRecord] = []
    public var appliances: [ApplianceRecord] = []
    public var scenarios: [SavingsScenarioRecord] = []

    public init(repository: PersistenceRepositoryProtocol = CoreDataPersistenceRepository.shared) {
        self.repository = repository
    }

    public func load(userEmail: String) {
        bills = repository.fetchBills(for: userEmail)
        appliances = repository.fetchAppliances(for: userEmail)
        scenarios = repository.fetchScenarios(for: userEmail)
    }

    public var currencySymbol: String {
        bills.first?.currencySymbol ?? "Rs."
    }

    public func activeAppliance(selectedID: UUID?, selectedName: String) -> ApplianceRecord? {
        if let id = selectedID {
            return appliances.first(where: { $0.id == id })
        }
        return appliances.first(where: { $0.name.lowercased() == selectedName.lowercased() })
    }

    public func calculateSimulation(
        selectedAppliance: ApplianceRecord?,
        baselineHours: Double,
        targetHours: Double
    ) -> SimulationMetrics {
        let totalBillKwh = bills.first?.totalKWh ?? max(appliances.reduce(0.0) { $0 + $1.estimatedMonthlyKwh }, 180.0)

        let oldCalibratedKwh: Double
        if let app = selectedAppliance {
            let item = ApplianceCalibrationService.shared.calibrateSingleAppliance(
                appliance: app,
                allAppliances: appliances,
                targetBillKwh: totalBillKwh
            )
            oldCalibratedKwh = item.calibratedKwh
        } else {
            oldCalibratedKwh = totalBillKwh * 0.40
        }

        let safeBaseHours = max(baselineHours, 0.5)
        let kwhPerHour = oldCalibratedKwh / safeBaseHours
        let newCalibratedKwh = kwhPerHour * max(0.0, targetHours)
        let kwhDelta = oldCalibratedKwh - newCalibratedKwh
        let afterTotalKwh = max(0.0, totalBillKwh - kwhDelta)

        let costDelta: Double
        let beforeCost: Double
        let afterCost: Double
        if currencySymbol == "$" {
            let rate = (bills.first.map { $0.totalKWh > 0 ? $0.effectiveMonthlyAmount / $0.totalKWh : 0.288 }) ?? 0.288
            beforeCost = totalBillKwh * rate
            afterCost = afterTotalKwh * rate
            costDelta = beforeCost - afterCost
        } else {
            beforeCost = CEBTariffCalculator.estimateDomesticCost(kwh: totalBillKwh)
            afterCost = CEBTariffCalculator.estimateDomesticCost(kwh: afterTotalKwh)
            costDelta = beforeCost - afterCost
        }

        return SimulationMetrics(
            kwhDelta: kwhDelta,
            costDelta: costDelta,
            oldKwh: oldCalibratedKwh,
            newKwh: newCalibratedKwh,
            beforeTotalBillKwh: totalBillKwh,
            afterTotalBillKwh: afterTotalKwh,
            beforeBillCost: beforeCost,
            afterBillCost: afterCost
        )
    }

    public func saveScenario(_ scenario: SavingsScenarioRecord) throws {
        try repository.saveScenario(scenario)
        scenarios = repository.fetchScenarios(for: scenario.userEmail)
    }

    public func deleteScenario(id: UUID, userEmail: String) throws {
        try repository.deleteScenario(id: id, userEmail: userEmail)
        scenarios = repository.fetchScenarios(for: userEmail)
    }
}
