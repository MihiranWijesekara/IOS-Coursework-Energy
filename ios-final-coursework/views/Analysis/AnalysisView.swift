//
//  AnalysisView.swift
//  ios-final-coursework
//

import SwiftUI

public struct AnalysisView: View {
    @EnvironmentObject var navState: AppNavigationState
    @ObservedObject private var weatherService = WeatherService.shared
    @State private var bills: [BillRecord] = []
    @State private var prediction: EnergyPrediction?

    public init() {}

    private var forecastSubtitle: String {
        if let p = prediction {
            return "Updated forecast · \(String(format: "%.0f", p.predictedKWh)) kWh"
        }
        return "Import a bill to see your forecast"
    }

    private var footnoteText: String {
        if let latest = bills.first {
            return "\(latest.billingMonth) bill is the basis for your current analysis.\nEstimates are not live meter readings."
        }
        return "Import a bill to start your analysis.\nEstimates are not live meter readings."
    }

    public var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    Text("ENERGYLENS")
                        .font(.caption.weight(.bold))
                        .foregroundColor(EnergyLensTheme.textSecondary)
                        .tracking(0.8)
                        .padding(.top, 12)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Analysis")
                            .font(.title.weight(.bold))
                            .foregroundColor(.white)

                        Text("See where your energy goes, and what comes\nnext.")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.92))
                            .lineSpacing(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(EnergyLensTheme.cardGradient)
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)

                    Text("Your household")
                        .font(.title3.weight(.bold))
                        .foregroundColor(EnergyLensTheme.textPrimary)
                        .padding(.top, 6)

                    VStack(spacing: 0) {
                        analysisRow(
                            icon: "doc.text.fill",
                            iconBg: EnergyLensTheme.iconGreenBg,
                            title: "Bill Analysis",
                            subtitle: "Import and understand your electricity bill",
                            showDivider: true,
                            isHighlighted: false
                        ) { navState.navigate(to: .billAnalysis) }

                        analysisRow(
                            icon: "chart.bar.fill",
                            iconBg: EnergyLensTheme.iconOrangeBg,
                            title: "Consumption Breakdown",
                            subtitle: "Estimated usage by appliance category",
                            showDivider: true,
                            isHighlighted: false
                        ) { navState.navigate(to: .consumptionBreakdown) }

                        analysisRow(
                            icon: "powerplug.fill",
                            iconBg: EnergyLensTheme.iconPurpleBg,
                            title: "Appliances",
                            subtitle: "Manage power ratings and usage profiles",
                            showDivider: true,
                            isHighlighted: false
                        ) { navState.navigate(to: .appliances) }

                        analysisRow(
                            icon: "chart.line.uptrend.xyaxis",
                            iconBg: EnergyLensTheme.iconTealBg,
                            title: "Next Month Prediction",
                            subtitle: forecastSubtitle,
                            showDivider: false,
                            isHighlighted: true
                        ) { navState.navigate(to: .nextMonthPrediction) }
                    }
                    .background(EnergyLensTheme.cardBackground)
                    .cornerRadius(16)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))

                    Text("Explore scenarios")
                        .font(.title3.weight(.bold))
                        .foregroundColor(EnergyLensTheme.textPrimary)
                        .padding(.top, 10)

                    VStack(spacing: 0) {
                        analysisRow(
                            icon: "slider.horizontal.3",
                            iconBg: EnergyLensTheme.iconGreenBg,
                            title: "Energy Saving Simulator",
                            subtitle: "Test a change in the Savings tab with CEB tariff slabs",
                            showDivider: false,
                            isHighlighted: false
                        ) { navState.navigate(to: .savingsSimulator) }
                    }
                    .background(EnergyLensTheme.cardBackground)
                    .cornerRadius(16)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))

                    Text(footnoteText)
                        .font(.caption)
                        .foregroundColor(EnergyLensTheme.textSecondary)
                        .lineSpacing(2)
                        .padding(.top, 4)
                        .padding(.bottom, 20)
                }
                .padding(.horizontal, 20)
            }

            CustomTabBar(selectedTab: $navState.selectedTab) { tab in
                switch tab {
                case .home: navState.navigate(to: .home)
                case .analysis: navState.navigate(to: .analysis)
                case .savings: navState.navigate(to: .savingsSimulator)
                case .profile: navState.navigate(to: .profile)
                }
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .task {
            bills = CoreDataPersistenceRepository.shared.fetchBills(for: navState.email)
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

    @ViewBuilder
    private func analysisRow(
        icon: String,
        iconBg: Color,
        title: String,
        subtitle: String,
        showDivider: Bool,
        isHighlighted: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(iconBg)
                            .frame(width: 36, height: 36)
                        Image(systemName: icon)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.white)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(title)
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textPrimary)
                        Text(subtitle)
                            .font(.caption)
                            .foregroundColor(EnergyLensTheme.textSecondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.medium))
                        .foregroundColor(EnergyLensTheme.textMuted)
                }
                .padding(.vertical, 14)
                .padding(.horizontal, 16)
                .background(isHighlighted ? EnergyLensTheme.mintHighlight : EnergyLensTheme.cardBackground)

                if showDivider {
                    Divider()
                        .padding(.leading, 64)
                        .background(EnergyLensTheme.fieldBorder)
                }
            }
        }
    }
}
