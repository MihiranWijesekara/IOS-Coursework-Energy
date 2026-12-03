//
//  TariffAndCalibrationTests.swift
//  ios-final-courseworkTests
//
//  Swift Testing suite for progressive CEB D-1/D-2 tariff slabs,
//  bill-calibrated appliance disaggregation, and weather AC load math.
//

import Foundation
import Testing
@testable import ios_final_coursework

@Suite("CEB Tariff, Calibration & Weather")
struct TariffAndCalibrationTests {

    @Test("Computes CEB progressive domestic tariff across all 5 consumption slabs", arguments: [
        (0.0, 0.0),
        (25.0, (25.0 * 8.0 + 150.0) * 1.025),
        (50.0, (30.0 * 8.0 + 20.0 * 20.0 + 300.0) * 1.025),
        (80.0, (60.0 * 16.0 + 20.0 * 25.0 + 400.0) * 1.025),
        (120.0, (60.0 * 16.0 + 30.0 * 25.0 + 30.0 * 45.0 + 1000.0) * 1.025),
        (220.0, (60.0 * 16.0 + 30.0 * 25.0 + 90.0 * 45.0 + 40.0 * 65.0 + 1500.0) * 1.025)
    ])
    func cebDomesticTariffSlabs(kwh: Double, expectedLKR: Double) {
        let actual = CEBTariffCalculator.estimateDomesticCost(kwh: kwh)
        #expect(abs(actual - expectedLKR) < 0.01)
    }

    @Test("Marginal CEB savings delta captures fixed-charge cliff drop below 90 kWh")
    func marginalDeltaAcrossCliff() {
        let delta = CEBTariffCalculator.marginalDeltaLKR(beforeTotalKwh: 100, afterTotalKwh: 85)
        // Dropping from 100 kWh (1000 fixed + 45/kWh) to 85 kWh (400 fixed + 25/kWh) saves far more than flat rate
        #expect(delta > 1000.0)
    }

    @Test("Tariff cliff insight identifies next lower slab threshold")
    func tariffCliffInsightThresholds() {
        let high = CEBTariffCalculator.tariffCliffInsight(for: 195)
        #expect(high?.threshold == 180)
        #expect(high?.kwhToDrop == 15)

        let mid = CEBTariffCalculator.tariffCliffInsight(for: 105)
        #expect(mid?.threshold == 90)

        let low = CEBTariffCalculator.tariffCliffInsight(for: 45)
        #expect(low == nil)
    }

    @Test("Calibrates appliance shares proportionally to match metered bill kWh")
    func proportionalApplianceCalibration() {
        let ac = ApplianceRecord(userEmail: "a@test.com", name: "AC", category: "Cooling", powerW: 1200, quantity: 1, hoursPerDay: 5.0)
        let fridge = ApplianceRecord(userEmail: "a@test.com", name: "Fridge", category: "Refrigeration", powerW: 150, quantity: 1, hoursPerDay: 24.0)

        let result = ApplianceCalibrationService.shared.calibrateAppliances(
            appliances: [ac, fridge],
            targetBillKwh: 120.0
        )

        let sumCalibrated = result.items.reduce(0.0) { $0 + $1.calibratedKwh }
        #expect(abs(sumCalibrated - 120.0) < 0.01)
        #expect(result.highestConsumer?.name == "AC")
    }

    @Test("Weekly appliance usage scales by 4.33 weeks per month")
    func weeklyApplianceMonthlyKwh() {
        let washer = ApplianceRecord(name: "Washer", powerW: 500, quantity: 1, hoursPerDay: 2.0, usageMode: "Weekly", daysPerWeek: 3)
        let expected = (500.0 * 2.0 * 3.0 * 4.33) / 1000.0
        #expect(abs(washer.estimatedMonthlyKwh - expected) < 0.01)
    }

    @Test("Maps WMO weather codes to cooling demand advice", arguments: [
        (0, 33.0, "Sunny & Clear"),
        (3, 27.0, "Overcast"),
        (61, 25.0, "Rain"),
        (95, 26.0, "Thunderstorm")
    ])
    func weatherCodeMapping(code: Int, temp: Double, expectedCondition: String) {
        let mapped = WeatherService.mapWeatherCode(code, temperature: temp)
        #expect(mapped.condition == expectedCondition)
    }
}
