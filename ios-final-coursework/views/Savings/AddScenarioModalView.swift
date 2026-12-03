//
//  AddScenarioModalView.swift
//  ios-final-coursework
//

import SwiftUI

public struct AddScenarioModalView: View {
    @EnvironmentObject var navState: AppNavigationState
    @State private var vm = SavingsSimulatorViewModel()

    @State private var selectedAppliance: String = "Air Conditioner"
    @State private var savingAdjustment: String = "Reduce hours per day"
    @State private var newUsageHours: Double = 4.0

    let appliances = ["Air Conditioner", "Refrigerator", "Fan", "TV", "Washing Machine"]
    let adjustments = ["Reduce hours per day", "Turn off on peak hours", "Upgrade to Inverter"]

    public init() {}

    private var matchedAppliance: ApplianceRecord? {
        vm.appliances.first { $0.name.lowercased() == selectedAppliance.lowercased() }
    }

    private var baselineHours: Double {
        matchedAppliance?.hoursPerDay ?? navState.currentAcHours
    }

    private var simulation: SimulationMetrics {
        vm.calculateSimulation(
            selectedAppliance: matchedAppliance,
            baselineHours: baselineHours,
            targetHours: newUsageHours
        )
    }

    public var body: some View {
        ZStack {
            Color(red: 0.08, green: 0.22, blue: 0.22)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                VStack(spacing: 16) {
                    Capsule()
                        .fill(Color.gray.opacity(0.4))
                        .frame(width: 44, height: 5)
                        .padding(.top, 10)

                    HStack {
                        Button {
                            navState.navigate(to: .savingsSimulator)
                        } label: {
                            Text("Cancel")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(EnergyLensTheme.darkNavyCard)
                                .clipShape(Capsule())
                        }

                        Spacer()

                        Text("Add Scenario")
                            .font(.headline)
                            .foregroundColor(EnergyLensTheme.textPrimary)

                        Spacer()

                        Button {
                            navState.selectedAppliance = selectedAppliance
                            navState.simulationHours = newUsageHours

                            let sim = simulation
                            let scenario = SavingsScenarioRecord(
                                userEmail: navState.email,
                                scenarioTitle: savingAdjustment,
                                applianceName: selectedAppliance,
                                adjustmentType: savingAdjustment,
                                originalHoursPerDay: baselineHours,
                                targetHoursPerDay: newUsageHours,
                                estimatedKwhSaved: max(0, sim.kwhDelta),
                                estimatedLkrSaved: max(0, sim.costDelta)
                            )
                            try? vm.saveScenario(scenario)
                            navState.navigate(to: .savingsSimulator)
                        } label: {
                            Text("Done")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(EnergyLensTheme.darkNavyCard)
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)

                    Text("Choose an appliance and adjust its daily usage.")
                        .font(.subheadline)
                        .foregroundColor(EnergyLensTheme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)

                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Appliance").font(.caption).foregroundColor(EnergyLensTheme.textSecondary)
                            let availableList = vm.appliances.isEmpty ? appliances : vm.appliances.map(\.name)
                            Menu {
                                ForEach(availableList, id: \.self) { app in
                                    Button(app) { selectedAppliance = app }
                                }
                            } label: {
                                HStack {
                                    Text(selectedAppliance).font(.body).foregroundColor(EnergyLensTheme.textPrimary)
                                    Spacer()
                                    Image(systemName: "chevron.down").font(.caption.weight(.semibold)).foregroundColor(EnergyLensTheme.textSecondary)
                                }
                            }
                        }

                        Divider().background(EnergyLensTheme.fieldBorder)

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Saving adjustment").font(.caption).foregroundColor(EnergyLensTheme.textSecondary)
                            Menu {
                                ForEach(adjustments, id: \.self) { adj in
                                    Button(adj) { savingAdjustment = adj }
                                }
                            } label: {
                                HStack {
                                    Text(savingAdjustment).font(.body).foregroundColor(EnergyLensTheme.textPrimary)
                                    Spacer()
                                    Image(systemName: "chevron.down").font(.caption.weight(.semibold)).foregroundColor(EnergyLensTheme.textSecondary)
                                }
                            }
                        }
                    }
                    .padding(18)
                    .background(EnergyLensTheme.cardBackground)
                    .cornerRadius(16)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))
                    .padding(.horizontal, 20)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("New usage").font(.headline).foregroundColor(EnergyLensTheme.textPrimary)

                        HStack {
                            Button { if newUsageHours > 0 { newUsageHours -= 1 } } label: {
                                Image(systemName: "minus")
                                    .font(.headline)
                                    .foregroundColor(EnergyLensTheme.accentGreen)
                                    .frame(width: 44, height: 44)
                                    .background(EnergyLensTheme.cardBackground)
                                    .cornerRadius(10)
                            }
                            Spacer()
                            Text("\(Int(newUsageHours)) h/day")
                                .font(.title.weight(.bold))
                                .foregroundColor(EnergyLensTheme.textPrimary)
                            Spacer()
                            Button { if newUsageHours < 12 { newUsageHours += 1 } } label: {
                                Image(systemName: "plus")
                                    .font(.headline)
                                    .foregroundColor(EnergyLensTheme.accentGreen)
                                    .frame(width: 44, height: 44)
                                    .background(EnergyLensTheme.cardBackground)
                                    .cornerRadius(10)
                            }
                        }

                        Slider(value: $newUsageHours, in: 0...12, step: 1)
                            .tint(EnergyLensTheme.accentGreen)

                        Text("Current usage · \(String(format: "%.0f", baselineHours)) h/day. Progressive CEB estimate: ≈ \(vm.currencySymbol) \(String(format: "%.0f", simulation.costDelta))/mo saved.")
                            .font(.caption)
                            .foregroundColor(EnergyLensTheme.textSecondary)
                    }
                    .padding(18)
                    .background(EnergyLensTheme.infoSkyBlueBg)
                    .cornerRadius(18)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 36)
                }
                .background(EnergyLensTheme.screenBackground)
                .cornerRadius(24)
            }
        }
        .onAppear { vm.load(userEmail: navState.email) }
    }
}
