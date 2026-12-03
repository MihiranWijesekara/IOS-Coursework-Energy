//
//  WhyThisPredictionView.swift
//  ios-final-coursework
//

import SwiftUI

public struct WhyThisPredictionView: View {
    @EnvironmentObject var navState: AppNavigationState
    @ObservedObject private var weatherService = WeatherService.shared
    @State private var prediction: EnergyPrediction?

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CustomBackButton(title: "Prediction") {
                navState.navigate(to: .nextMonthPrediction)
            }
            .padding(.top, 12)
            .padding(.bottom, 20)
            .padding(.horizontal, 24)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Why this prediction?")
                            .font(.largeTitle.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textPrimary)

                        Text("Based on your historical consumption, weather forecast, and appliance usage.")
                            .font(.subheadline)
                            .foregroundColor(EnergyLensTheme.textSecondary)
                            .lineSpacing(2)
                    }

                    Text("Estimated influences")
                        .font(.title3.weight(.bold))
                        .foregroundColor(EnergyLensTheme.textPrimary)

                    if let p = prediction {
                        VStack(spacing: 16) {
                            influenceRow(
                                name: "Weather impact · \(String(format: "%.1f", p.temperatureC))°C, \(String(format: "%.0f", p.humidityPercent))% humidity",
                                value: "+\(String(format: "%.1f", p.coolingLoadImpactPercent))%",
                                ratio: CGFloat(min(1.0, p.coolingLoadImpactPercent / 40.0)),
                                color: EnergyLensTheme.accentGreen
                            )

                            influenceRow(
                                name: "Historical usage · \(p.billsAnalyzed) saved \(p.billsAnalyzed == 1 ? "bill" : "bills")",
                                value: "\(String(format: "%.0f", p.historicalAvgKWh)) kWh/mo",
                                ratio: ratio(p.historicalAvgKWh, of: p),
                                color: EnergyLensTheme.darkNavyCard
                            )

                            influenceRow(
                                name: "Appliance calibration · \(p.calibratedApplianceCount) \(p.calibratedApplianceCount == 1 ? "appliance" : "appliances")",
                                value: "\(String(format: "%.0f", p.applianceMonthlyKWh)) kWh/mo",
                                ratio: ratio(p.applianceMonthlyKWh, of: p),
                                color: Color(red: 0.20, green: 0.50, blue: 0.70)
                            )

                            influenceRow(
                                name: "Household occupants · \(p.occupants) \(p.occupants == 1 ? "person" : "people")",
                                value: "\(p.occupants) people",
                                ratio: min(1.0, CGFloat(p.occupants) / 10.0),
                                color: Color(red: 0.50, green: 0.25, blue: 0.70)
                            )

                            influenceRow(
                                name: "Effective tariff · \(p.currency) \(String(format: "%.2f", p.effectiveRatePerKWh))/kWh",
                                value: "\(p.currency) \(String(format: "%.0f", p.predictedCost))",
                                ratio: CGFloat(min(1.0, max(0.12, p.effectiveRatePerKWh / 60.0))),
                                color: Color(red: 0.88, green: 0.52, blue: 0.15)
                            )
                        }
                        .padding(18)
                        .background(EnergyLensTheme.infoSkyBlueBg)
                        .cornerRadius(18)
                    } else {
                        Text("Save at least one electricity bill to see what drives your prediction.")
                            .font(.subheadline)
                            .foregroundColor(EnergyLensTheme.textSecondary)
                            .padding(18)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(EnergyLensTheme.infoSkyBlueBg)
                            .cornerRadius(18)
                    }

                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: "info.circle")
                            .font(.title3)
                            .foregroundColor(EnergyLensTheme.purpleText)
                            .padding(.top, 2)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("How to read these factors")
                                .font(.headline)
                                .foregroundColor(EnergyLensTheme.textPrimary)

                            Text("Relative influences against the model baseline. They are not additive shares and do not sum to the \(prediction.map { String(format: "%.0f", $0.predictedKWh) } ?? "--") kWh forecast.")
                                .font(.caption)
                                .foregroundColor(EnergyLensTheme.textSecondary)
                                .lineSpacing(2)
                        }
                    }
                    .padding(18)
                    .background(EnergyLensTheme.purpleCardBg)
                    .cornerRadius(16)

                    Text("Weather, your \(prediction?.occupants ?? navState.occupants)-person household, saved bill history, and calibrated appliances are combined by the \((prediction?.usedCoreML ?? false) ? "on-device Core ML model" : "regression model") to estimate next month's usage.")
                        .font(.caption)
                        .foregroundColor(EnergyLensTheme.textSecondary)
                        .lineSpacing(2)
                        .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .task {
            await weatherService.fetchWeather(forTown: navState.town)
            let bills = CoreDataPersistenceRepository.shared.fetchBills(for: navState.email)
            let apps = CoreDataPersistenceRepository.shared.fetchAppliances(for: navState.email)
            let user = CoreDataPersistenceRepository.shared.findUser(email: navState.email)
            prediction = await EnergyPredictionService.shared.predictNextMonth(
                bills: bills,
                appliances: apps,
                user: user,
                temperatureC: weatherService.currentTemperature,
                humidityPercent: weatherService.currentHumidity,
                occupants: user?.occupants ?? navState.occupants
            )
        }
    }

    private func ratio(_ value: Double, of p: EnergyPrediction) -> CGFloat {
        let denom = max(p.predictedKWh, 1)
        return CGFloat(min(1.0, max(0.0, value / denom)))
    }

    @ViewBuilder
    private func influenceRow(name: String, value: String, ratio: CGFloat, color: Color) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text(name).font(.subheadline).foregroundColor(EnergyLensTheme.textPrimary)
                Spacer()
                Text(value).font(.subheadline.weight(.bold)).foregroundColor(EnergyLensTheme.textPrimary)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(EnergyLensTheme.cardBackground.opacity(0.8))
                        .frame(height: 6)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(color)
                        .frame(width: max(geo.size.width * ratio, 6), height: 6)
                }
            }
            .frame(height: 6)
        }
    }
}
