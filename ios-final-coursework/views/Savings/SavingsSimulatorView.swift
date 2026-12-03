//
//  SavingsSimulatorView.swift
//  ios-final-coursework
//

import SwiftUI

public struct SavingsSimulatorView: View {
    @EnvironmentObject var navState: AppNavigationState
    @State private var vm = SavingsSimulatorViewModel()
    @State private var dailyHours: Double = 4.0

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
            targetHours: dailyHours
        )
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

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Savings")
                            .font(.largeTitle.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textPrimary)
                        Text("Energy Saving Simulator")
                            .font(.title3.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textPrimary)
                        Text("Explore how small changes affect your progressive CEB tariff bill.")
                            .font(.subheadline)
                            .foregroundColor(EnergyLensTheme.textSecondary)
                    }

                    Button {
                        navState.navigate(to: .appliances)
                    } label: {
                        HStack(spacing: 14) {
                            let appName = activeAppliance?.name ?? navState.selectedAppliance
                            let iconName = ApplianceCalibrationService.shared.iconForCategory(activeAppliance?.category ?? appName)
                            Image(systemName: iconName)
                                .font(.title3)
                                .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                                .frame(width: 24)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(appName)
                                    .font(.headline)
                                    .foregroundColor(EnergyLensTheme.textPrimary)
                                Text("Current · \(String(format: "%.1f", baselineHours)) h/day")
                                    .font(.caption)
                                    .foregroundColor(EnergyLensTheme.textSecondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(EnergyLensTheme.textMuted)
                        }
                        .padding(16)
                        .background(EnergyLensTheme.cardBackground)
                        .cornerRadius(16)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    VStack(spacing: 12) {
                        Text("NEW DAILY USAGE")
                            .font(.caption2.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textSecondary)
                            .tracking(0.6)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        HStack {
                            Button { if dailyHours > 0 { dailyHours -= 1 } } label: {
                                Image(systemName: "minus")
                                    .font(.headline)
                                    .foregroundColor(EnergyLensTheme.accentGreen)
                                    .frame(width: 44, height: 44)
                                    .background(EnergyLensTheme.secondarySurface)
                                    .cornerRadius(10)
                            }
                            Spacer()
                            Text("\(Int(dailyHours)) h/day")
                                .font(.title.weight(.bold))
                                .foregroundColor(EnergyLensTheme.textPrimary)
                            Spacer()
                            Button { if dailyHours < 24 { dailyHours += 1 } } label: {
                                Image(systemName: "plus")
                                    .font(.headline)
                                    .foregroundColor(EnergyLensTheme.accentGreen)
                                    .frame(width: 44, height: 44)
                                    .background(EnergyLensTheme.secondarySurface)
                                    .cornerRadius(10)
                            }
                        }

                        Slider(value: $dailyHours, in: 0...max(12, baselineHours + 2), step: 1)
                            .tint(EnergyLensTheme.accentGreen)

                        HStack {
                            Text("0 h").font(.caption).foregroundColor(EnergyLensTheme.textSecondary)
                            Spacer()
                            Text("\(Int(max(12, baselineHours + 2))) h").font(.caption).foregroundColor(EnergyLensTheme.textSecondary)
                        }
                    }
                    .padding(18)
                    .background(EnergyLensTheme.cardBackground)
                    .cornerRadius(16)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))

                    // Result Highlight Card (handles both Savings & Cost Increase)
                    VStack(alignment: .leading, spacing: 10) {
                        Text(metrics.isSavings ? "Estimated monthly saving (CEB progressive)" : "Estimated monthly cost increase")
                            .font(.caption.weight(.medium))
                            .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))

                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(String(format: "%@%.0f", metrics.isSavings ? "" : "+", abs(metrics.kwhDelta)))
                                .font(.system(size: 42, weight: .bold))
                                .foregroundColor(.white)
                            Text("kWh/month")
                                .font(.headline)
                                .foregroundColor(.white)
                        }

                        Text(String(format: "≈ %@ %@ %.0f/month", metrics.isSavings ? "" : "+", vm.currencySymbol, abs(metrics.costDelta)))
                            .font(.title3.weight(.bold))
                            .foregroundColor(.white)

                        let targetName = activeAppliance?.name ?? navState.selectedAppliance
                        Text("Calibrated \(targetName) contribution: \(Int(round(metrics.oldKwh))) → \(Int(round(metrics.newKwh))) kWh. Computed using progressive CEB D-1/D-2 slab deltas.")
                            .font(.caption)
                            .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                            .lineSpacing(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(metrics.isSavings ? EnergyLensTheme.cardGradient : LinearGradient(colors: [Color(red: 0.55, green: 0.18, blue: 0.14), Color(red: 0.75, green: 0.28, blue: 0.18)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)

                    // Saved Scenarios Section
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Saved Scenarios").font(.headline).foregroundColor(EnergyLensTheme.textPrimary)
                            Spacer()
                            Text("\(vm.scenarios.count)")
                                .font(.caption.weight(.bold))
                                .foregroundColor(EnergyLensTheme.accentGreen)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(EnergyLensTheme.mintHighlight)
                                .clipShape(Capsule())
                        }

                        if vm.scenarios.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "lightbulb.slash")
                                    .font(.title)
                                    .foregroundColor(EnergyLensTheme.textSecondary)
                                Text("No Saved Scenarios")
                                    .font(.headline)
                                    .foregroundColor(EnergyLensTheme.textPrimary)
                                Text("Tap 'Add Scenario' below to model custom appliance reductions and calculate progressive CEB savings.")
                                    .font(.caption)
                                    .foregroundColor(EnergyLensTheme.textSecondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 16)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 20)
                            .background(EnergyLensTheme.cardBackground)
                            .cornerRadius(16)
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))
                        } else {
                            ForEach(vm.scenarios) { scenario in
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(scenario.scenarioTitle)
                                            .font(.subheadline.weight(.bold))
                                            .foregroundColor(EnergyLensTheme.textPrimary)
                                        Text("\(scenario.applianceName) · \(String(format: "%.0f", scenario.originalHoursPerDay))h → \(String(format: "%.0f", scenario.targetHoursPerDay))h/day")
                                            .font(.caption)
                                            .foregroundColor(EnergyLensTheme.textSecondary)
                                        Text("Save \(String(format: "%.0f", scenario.estimatedKwhSaved)) kWh · ≈ \(vm.currencySymbol) \(String(format: "%.0f", scenario.estimatedLkrSaved))/mo")
                                            .font(.caption.weight(.semibold))
                                            .foregroundColor(EnergyLensTheme.accentGreen)
                                    }
                                    Spacer()
                                    Button {
                                        try? vm.deleteScenario(id: scenario.id, userEmail: navState.email)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.subheadline)
                                            .foregroundColor(.red.opacity(0.8))
                                            .frame(width: 36, height: 36)
                                            .background(Color.red.opacity(0.08))
                                            .clipShape(Circle())
                                    }
                                    .buttonStyle(.borderless)
                                }
                                .padding(16)
                                .background(EnergyLensTheme.cardBackground)
                                .cornerRadius(16)
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))
                            }
                        }
                    }

                    VStack(spacing: 12) {
                        GradientButton(title: "Run Simulation") {
                            navState.simulationHours = dailyHours
                            navState.navigate(to: .simulationResult)
                        }

                        Button {
                            navState.navigate(to: .addScenarioModal)
                        } label: {
                            Text("Add Scenario")
                                .font(.headline)
                                .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(EnergyLensTheme.infoSkyBlueBg)
                                .cornerRadius(14)
                        }
                    }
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
        .onAppear {
            vm.load(userEmail: navState.email)
            if navState.simulationHours > 0 {
                dailyHours = navState.simulationHours
            }
        }
    }
}
