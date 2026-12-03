//
//  ApplianceCalibrationService.swift
//  ios-final-coursework
//
//  Calculates appliance consumption and calibrates proportionally against actual electricity bills.
//

import Foundation
import SwiftUI

public struct CalibratedApplianceItem: Identifiable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var rawKwh: Double
    public var calibratedKwh: Double
    public var percentage: Double
    public var icon: String
    public var color: Color

    public init(
        id: UUID = UUID(),
        name: String,
        rawKwh: Double,
        calibratedKwh: Double,
        percentage: Double,
        icon: String,
        color: Color
    ) {
        self.id = id
        self.name = name
        self.rawKwh = rawKwh
        self.calibratedKwh = calibratedKwh
        self.percentage = percentage
        self.icon = icon
        self.color = color
    }
}

public final class ApplianceCalibrationService: Sendable {
    public static let shared = ApplianceCalibrationService()

    private init() {}

    public func calibrateAppliances(
        appliances: [ApplianceRecord],
        targetBillKwh: Double?
    ) -> (items: [CalibratedApplianceItem], totalKwh: Double, highestConsumer: CalibratedApplianceItem?) {
        guard !appliances.isEmpty else {
            return ([], targetBillKwh ?? 0, nil)
        }

        let uncalibrated = appliances.map { ($0, $0.estimatedMonthlyKwh) }
        let sumRawKwh = uncalibrated.reduce(0.0) { $0 + $1.1 }
        let totalTarget = (targetBillKwh != nil && targetBillKwh! > 0) ? targetBillKwh! : max(sumRawKwh, 1.0)

        var resultItems: [CalibratedApplianceItem] = []
        for (idx, entry) in uncalibrated.enumerated() {
            let app = entry.0
            let rawKwh = entry.1
            let proportion = sumRawKwh > 0 ? (rawKwh / sumRawKwh) : (1.0 / Double(appliances.count))
            let calibratedKwh = proportion * totalTarget
            let item = CalibratedApplianceItem(
                id: app.id,
                name: app.name,
                rawKwh: rawKwh,
                calibratedKwh: calibratedKwh,
                percentage: proportion,
                icon: iconForCategory(app.category ?? app.name),
                color: colorForIndex(idx)
            )
            resultItems.append(item)
        }

        resultItems.sort { $0.calibratedKwh > $1.calibratedKwh }
        return (resultItems, totalTarget, resultItems.first)
    }

    public static func defaultCalibratedItems(totalBillKwh: Double = 180.0) -> [CalibratedApplianceItem] {
        [
            CalibratedApplianceItem(name: "Air Conditioner", rawKwh: 72, calibratedKwh: totalBillKwh * 0.40, percentage: 0.40, icon: "air.conditioner.horizontal", color: Color(red: 0.12, green: 0.55, blue: 0.32)),
            CalibratedApplianceItem(name: "Refrigerator", rawKwh: 45, calibratedKwh: totalBillKwh * 0.25, percentage: 0.25, icon: "refrigerator", color: Color(red: 0.95, green: 0.60, blue: 0.10)),
            CalibratedApplianceItem(name: "Fans", rawKwh: 21.6, calibratedKwh: totalBillKwh * 0.12, percentage: 0.12, icon: "fanblades", color: Color(red: 0.55, green: 0.35, blue: 0.85)),
            CalibratedApplianceItem(name: "Lights", rawKwh: 14.4, calibratedKwh: totalBillKwh * 0.08, percentage: 0.08, icon: "lightbulb", color: Color(red: 0.90, green: 0.30, blue: 0.55)),
            CalibratedApplianceItem(name: "Others", rawKwh: 14.4, calibratedKwh: totalBillKwh * 0.08, percentage: 0.08, icon: "powerplug", color: Color(red: 0.25, green: 0.50, blue: 0.90)),
            CalibratedApplianceItem(name: "TV", rawKwh: 12.6, calibratedKwh: totalBillKwh * 0.07, percentage: 0.07, icon: "tv", color: Color(red: 0.95, green: 0.45, blue: 0.20))
        ]
    }

    public func calibrateSingleAppliance(
        appliance: ApplianceRecord,
        allAppliances: [ApplianceRecord],
        targetBillKwh: Double?
    ) -> CalibratedApplianceItem {
        let (items, _, _) = calibrateAppliances(appliances: allAppliances, targetBillKwh: targetBillKwh)
        if let match = items.first(where: { $0.id == appliance.id || $0.name.lowercased() == appliance.name.lowercased() }) {
            return match
        }
        let raw = appliance.estimatedMonthlyKwh
        let total = targetBillKwh ?? 180.0
        let prop = min(1.0, max(0.05, raw / max(total, 1.0)))
        return CalibratedApplianceItem(
            id: appliance.id,
            name: appliance.name,
            rawKwh: raw,
            calibratedKwh: prop * total,
            percentage: prop,
            icon: iconForCategory(appliance.category ?? appliance.name),
            color: Color(red: 0.12, green: 0.55, blue: 0.32)
        )
    }

    public func effectiveTariffRate(bill: BillRecord?) -> Double {
        if let b = bill, b.totalKWh > 0, b.effectiveMonthlyAmount > 0 {
            return b.effectiveMonthlyAmount / b.totalKWh
        }
        return 43.75
    }

    public func estimateMonthlyCost(calibratedKwh: Double, bill: BillRecord?) -> Double {
        calibratedKwh * effectiveTariffRate(bill: bill)
    }

    public func iconForCategory(_ category: String) -> String {
        switch category.lowercased() {
        case "cooling", "air conditioner", "ac": return "air.conditioner.horizontal"
        case "refrigeration", "fridge", "refrigerator": return "refrigerator"
        case "ventilation", "fan", "fans", "ceiling fans": return "fanblades"
        case "entertainment", "tv", "smart tv", "television": return "tv"
        case "cleaning", "washing machine": return "sparkles"
        case "lighting", "light", "lights", "led lighting": return "lightbulb"
        case "cooking", "microwave", "oven", "stove": return "stove"
        default: return "powerplug"
        }
    }

    public func colorForIndex(_ index: Int) -> Color {
        let palette: [Color] = [
            Color(red: 0.12, green: 0.55, blue: 0.32),
            Color(red: 0.95, green: 0.60, blue: 0.10),
            Color(red: 0.55, green: 0.35, blue: 0.85),
            Color(red: 0.90, green: 0.30, blue: 0.55),
            Color(red: 0.25, green: 0.50, blue: 0.90),
            Color(red: 0.95, green: 0.45, blue: 0.20),
            Color(red: 0.15, green: 0.65, blue: 0.60)
        ]
        return palette[index % palette.count]
    }
}
