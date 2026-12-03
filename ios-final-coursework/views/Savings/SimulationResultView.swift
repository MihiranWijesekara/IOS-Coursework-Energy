//
//  SimulationResultView.swift
//  ios-final-coursework
//

import SwiftUI

public struct SimulationResultView: View {
    @EnvironmentObject var navState: AppNavigationState
    @State private var vm = SavingsSimulatorViewModel()

    public init() {}

    private var activeAppliance: ApplianceRecord? {
        vm.activeAppliance(selectedID: navState.selectedApplianceId, selectedName: navState.selectedAppliance)
    }

    private var baselineHours: Double {
        activeAppliance?.hoursPerDay ?? navState.currentAcHours
    }

    private var metrics: SimulationMetrics {
        vm.calculateSimulation(
            selectedAppliance: activeAppliance,
            baselineHours: baselineHours,
            targetHours: navState.simulationHours
        )
    }

    private var appName: String {
        activeAppliance?.name ?? navState.selectedAppliance
    }

    private var monthName: String {
        if let first = vm.bills.first, !first.billingMonth.isEmpty {
            return first.billingMonth
        }
        return "Current"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CustomBackButton(title: "Savings") {
                navState.navigate(to: .savingsSimulator)
            }
            .padding(.top, 12)
            .padding(.bottom, 20)
            .padding(.horizontal, 24)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Simulation Result")
                        .font(.largeTitle.weight(.bold))
                        .foregroundColor(EnergyLensTheme.textPrimary)

                    HStack(spacing: 8) {
                        Image(systemName: metrics.isSavings ? "checkmark.circle" : "exclamationmark.triangle")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(metrics.isSavings ? EnergyLensTheme.accentGreen : .orange)

                        Text(metrics.isSavings ? "You can save" : "Increased usage")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(metrics.isSavings ? EnergyLensTheme.accentGreen : .orange)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(metrics.isSavings ? EnergyLensTheme.mintHighlight : EnergyLensTheme.alertYellowBg)
                    .clipShape(Capsule())

                    VStack(alignment: .leading, spacing: 10) {
                        Text(metrics.isSavings ? "Estimated monthly saving" : "Estimated monthly increase")
                            .font(.caption.weight(.medium))
                            .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))

                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(String(format: "%@%.0f", metrics.isSavings ? "" : "+", abs(metrics.kwhDelta)))
                                .font(.system(size: 50, weight: .bold))
                                .foregroundColor(.white)
                            Text("kWh/month")
                                .font(.title3.weight(.bold))
                                .foregroundColor(.white)
                        }

                        Text(String(format: "≈ %@ %@ %.0f/month", metrics.isSavings ? "" : "+", vm.currencySymbol, abs(metrics.costDelta)))
                            .font(.title2.weight(.bold))
                            .foregroundColor(.white)

                        Text("Bill impact: \(vm.currencySymbol) \(String(format: "%.0f", metrics.beforeBillCost)) → \(vm.currencySymbol) \(String(format: "%.0f", metrics.afterBillCost))")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(EnergyLensTheme.cardGradient)
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)

                    VStack(alignment: .leading, spacing: 16) {
                        Text(appName)
                            .font(.title3.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textPrimary)

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Before · \(String(format: "%.0f", baselineHours)) h/day")
                                    .font(.subheadline)
                                    .foregroundColor(EnergyLensTheme.textSecondary)
                                Spacer()
                                Text(String(format: "%.0f kWh", metrics.oldKwh))
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(EnergyLensTheme.textPrimary)
                            }
                            RoundedRectangle(cornerRadius: 3)
                                .fill(EnergyLensTheme.darkNavyCard)
                                .frame(height: 6)
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("After · \(String(format: "%.0f", navState.simulationHours)) h/day")
                                    .font(.subheadline)
                                    .foregroundColor(EnergyLensTheme.textSecondary)
                                Spacer()
                                Text(String(format: "%.0f kWh", metrics.newKwh))
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(EnergyLensTheme.textPrimary)
                            }

                            let ratio = metrics.oldKwh > 0 ? CGFloat(metrics.newKwh / metrics.oldKwh) : 0.66
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(EnergyLensTheme.secondarySurface)
                                        .frame(height: 6)
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(EnergyLensTheme.accentGreen)
                                        .frame(width: max(geo.size.width * min(1.0, ratio), 6), height: 6)
                                }
                            }
                            .frame(height: 6)
                        }

                        Divider().background(EnergyLensTheme.fieldBorder)

                        HStack {
                            Text(metrics.isSavings ? "Saving" : "Extra")
                                .font(.subheadline)
                                .foregroundColor(EnergyLensTheme.textSecondary)
                            Spacer()
                            Text(String(format: "%.0f kWh/month", abs(metrics.kwhDelta)))
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(EnergyLensTheme.textPrimary)
                        }
                    }
                    .padding(18)
                    .background(EnergyLensTheme.infoSkyBlueBg)
                    .cornerRadius(18)

                    Text("A calibrated scenario based on your \(monthName) bill using progressive Sri Lankan CEB D-1/D-2 tariff slabs.")
                        .font(.caption)
                        .foregroundColor(EnergyLensTheme.textSecondary)

                    GradientButton(title: "Try Another Scenario") {
                        navState.navigate(to: .savingsSimulator)
                    }
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .onAppear { vm.load(userEmail: navState.email) }
    }
}
