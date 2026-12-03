//
//  NextMonthPredictionView.swift
//  ios-final-coursework
//

import SwiftUI
import Charts

private struct ForecastChartPoint: Identifiable {
    let id = UUID()
    let month: String
    let kwh: Double
    let series: String
}

public struct NextMonthPredictionView: View {
    @EnvironmentObject var navState: AppNavigationState
    @ObservedObject private var weatherService = WeatherService.shared

    @State private var bills: [BillRecord] = []
    @State private var appliances: [ApplianceRecord] = []
    @State private var currentUser: UserRecord?
    @State private var prediction: EnergyPrediction?
    @State private var didLoad = false

    public init() {}

    private var latestKwh: Double { bills.first?.totalKWh ?? 0.0 }
    private var currencySymbol: String { prediction?.currency ?? "Rs." }
    private var forecastKwh: Double { round(prediction?.predictedKWh ?? 0) }
    private var forecastAmount: Double { round(prediction?.predictedCost ?? 0) }

    private var forecastMonthTitle: String {
        let nextDate = Calendar.current.date(byAdding: .month, value: 1, to: Date()) ?? Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return "\(formatter.string(from: nextDate).uppercased()) · UPDATED FORECAST"
    }

    private var chartPoints: [ForecastChartPoint] {
        let df = DateFormatter()
        df.dateFormat = "MMM"
        let recent = Array(bills.prefix(5).reversed())
        var points: [ForecastChartPoint] = []
        for bill in recent {
            let label: String
            if !bill.billingMonth.isEmpty {
                let first = bill.billingMonth.components(separatedBy: " ").first ?? bill.billingMonth
                label = first.count >= 3 ? String(first.prefix(3)) : bill.billingMonth
            } else {
                label = df.string(from: bill.actualBillingDate)
            }
            points.append(ForecastChartPoint(month: label, kwh: round(bill.totalKWh), series: "Actual"))
        }
        let nextDate = Calendar.current.date(byAdding: .month, value: 1, to: bills.first?.actualBillingDate ?? Date()) ?? Date()
        points.append(ForecastChartPoint(month: df.string(from: nextDate), kwh: forecastKwh, series: "Forecast"))
        return points
    }

    public var body: some View {
        Group {
            if didLoad && bills.isEmpty {
                PredictionEmptyView()
            } else {
                contentView
            }
        }
        .task {
            await loadPrediction()
        }
    }

    private func loadPrediction() async {
        bills = CoreDataPersistenceRepository.shared.fetchBills(for: navState.email)
        appliances = CoreDataPersistenceRepository.shared.fetchAppliances(for: navState.email)
        currentUser = CoreDataPersistenceRepository.shared.findUser(email: navState.email)
        didLoad = true

        await weatherService.fetchWeather(forTown: navState.town)
        prediction = await EnergyPredictionService.shared.predictNextMonth(
            bills: bills,
            appliances: appliances,
            user: currentUser,
            temperatureC: weatherService.currentTemperature,
            humidityPercent: weatherService.currentHumidity,
            occupants: currentUser?.occupants ?? navState.occupants
        )

        WidgetDataStore.shared.syncFrom(
            bills: bills,
            appliances: appliances,
            user: currentUser,
            temperatureC: weatherService.currentTemperature,
            humidityPercent: weatherService.currentHumidity
        )
    }

    private var contentView: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                CustomBackButton(title: "Analysis") {
                    navState.navigate(to: .analysis)
                }
                Spacer()
                if let p = prediction {
                    ShareLink(item: "EnergyLens Next Month Forecast: \(Int(round(p.predictedKWh))) kWh (\(p.currency) \(Int(round(p.predictedCost))))") {
                        Label("Share", systemImage: "square.and.arrow.up")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(EnergyLensTheme.accentGreen)
                    }
                }
            }
            .padding(.top, 12)
            .padding(.bottom, 20)
            .padding(.horizontal, 24)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Next Month Prediction")
                        .font(.largeTitle.weight(.bold))
                        .foregroundColor(EnergyLensTheme.textPrimary)

                    VStack(alignment: .leading, spacing: 10) {
                        Text(forecastMonthTitle)
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                            .tracking(0.6)

                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(String(format: "%.0f", forecastKwh))
                                .font(.system(size: 50, weight: .bold))
                                .foregroundColor(.white)
                            Text("kWh")
                                .font(.title3)
                                .foregroundColor(.white)
                        }

                        HStack {
                            Text("\(currencySymbol) \(String(format: "%.0f", forecastAmount))")
                                .font(.title2.weight(.bold))
                                .foregroundColor(.white)
                            Spacer()
                            Text("Estimated bill")
                                .font(.caption.weight(.medium))
                                .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                        }

                        Text("Prior usage: \(String(format: "%.0f", latestKwh)) kWh → Forecast: \(String(format: "%.0f", forecastKwh)) kWh")
                            .font(.caption)
                            .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(EnergyLensTheme.cardGradient)
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)

                    // Swift Charts Forecast Trend + CEB Tariff Cliff RuleMarks
                    VStack(alignment: .leading, spacing: 8) {
                        Chart {
                            ForEach(chartPoints) { pt in
                                LineMark(
                                    x: .value("Month", pt.month),
                                    y: .value("kWh", pt.kwh)
                                )
                                .foregroundStyle(by: .value("Series", pt.series))
                                .lineStyle(StrokeStyle(lineWidth: 2.5, dash: pt.series == "Forecast" ? [5, 4] : []))

                                PointMark(
                                    x: .value("Month", pt.month),
                                    y: .value("kWh", pt.kwh)
                                )
                                .foregroundStyle(pt.series == "Forecast" ? .orange : EnergyLensTheme.accentGreen)
                            }

                            RuleMark(y: .value("60 kWh Slab", 60))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                .foregroundStyle(.orange.opacity(0.5))

                            RuleMark(y: .value("90 kWh Slab", 90))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                .foregroundStyle(.red.opacity(0.4))
                        }
                        .frame(height: 170)
                        .padding(12)
                        .background(EnergyLensTheme.cardBackground)
                        .cornerRadius(14)
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))

                        Text("Past historical bill trend with projected \(String(format: "%.0f", forecastKwh)) kWh Core ML forecast based on appliance calibration and weather.")
                            .font(.caption)
                            .foregroundColor(EnergyLensTheme.textSecondary)
                    }

                    Text("What informs your forecast")
                        .font(.title3.weight(.bold))
                        .foregroundColor(EnergyLensTheme.textPrimary)
                        .padding(.top, 4)

                    VStack(spacing: 0) {
                        factorRow(icon: "cpu", title: (prediction?.usedCoreML ?? false) ? "On-device Core ML inference: Active" : "On-device Core ML inference: Regression fallback", showDivider: true)
                        factorRow(icon: "doc.text", title: "Historical Bills Analyzed: \(prediction?.billsAnalyzed ?? 0)", showDivider: true)
                        factorRow(icon: "clock.arrow.circlepath", title: "Historical Avg: \(String(format: "%.0f", prediction?.historicalAvgKWh ?? 0)) kWh", showDivider: true)
                        factorRow(icon: "powerplug", title: "Calibrated Appliances: \(String(format: "%.0f", prediction?.applianceMonthlyKWh ?? 0)) kWh/mo (\(appliances.count))", showDivider: true)
                        factorRow(icon: "person.2", title: "Household Occupants: \(prediction?.occupants ?? navState.occupants) people", showDivider: true)
                        factorRow(icon: "tag", title: "Effective Tariff: \(prediction?.currency ?? "Rs.") \(String(format: "%.2f", prediction?.effectiveRatePerKWh ?? 0))/kWh", showDivider: true)
                        factorRow(icon: "sun.haze", title: "Current Weather Temperature: \(String(format: "%.1f", weatherService.currentTemperature))°C", showDivider: false)
                    }
                    .background(EnergyLensTheme.cardBackground)
                    .cornerRadius(16)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))

                    Text("Forecast generated asynchronously on-device with Core ML. This is an estimate, not a guaranteed meter reading.")
                        .font(.caption)
                        .foregroundColor(EnergyLensTheme.textSecondary)

                    GradientButton(title: "View Prediction Details") {
                        navState.navigate(to: .whyThisPrediction)
                    }
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
    }

    @ViewBuilder
    private func factorRow(icon: String, title: String, showDivider: Bool) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.body)
                    .foregroundColor(EnergyLensTheme.textPrimary)
                    .frame(width: 24)
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(EnergyLensTheme.textPrimary)
                Spacer()
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 16)

            if showDivider {
                Divider()
                    .padding(.leading, 54)
                    .background(EnergyLensTheme.fieldBorder)
            }
        }
    }
}
