//
//  AppliancesEmptyView.swift
//  ios-final-coursework
//

import SwiftUI

public struct AppliancesEmptyView: View {
    @EnvironmentObject var navState: AppNavigationState

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CustomBackButton(title: "Analysis") {
                navState.navigate(to: .analysis)
            }
            .padding(.top, 12)
            .padding(.bottom, 20)
            .padding(.horizontal, 24)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Appliances")
                            .font(.largeTitle.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textPrimary)
                        Text("Manage your household appliances.")
                            .font(.subheadline)
                            .foregroundColor(EnergyLensTheme.textSecondary)
                    }

                    VStack(spacing: 16) {
                        Image(systemName: "powerplug")
                            .font(.largeTitle)
                            .foregroundColor(.white)
                            .padding(.top, 16)

                        Text("Add your first appliance")
                            .font(.title2.weight(.bold))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)

                        Text("Start with the appliances you use most,\nsuch as your AC, refrigerator and fans.")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.88))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 16)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 36)
                    .padding(.horizontal, 20)
                    .background(EnergyLensTheme.cardGradient)
                    .cornerRadius(22)
                    .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)

                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: "lightbulb")
                            .font(.title3)
                            .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                            .padding(.top, 2)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Calibrated to your bill")
                                .font(.headline)
                                .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                            Text("Your appliance profiles help calibrate breakdowns and saving scenarios to your bill.")
                                .font(.caption)
                                .foregroundColor(EnergyLensTheme.textSecondary)
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(EnergyLensTheme.infoSkyBlueBg)
                    .cornerRadius(16)

                    Spacer(minLength: 30)

                    Button {
                        if (try? CoreDataPersistenceRepository.shared.seedDefaultAppliances(for: navState.email)) != nil {
                            navState.navigate(to: .appliances)
                        }
                    } label: {
                        HStack {
                            Image(systemName: "sparkles")
                            Text("Load Standard Coursework Appliances")
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(EnergyLensTheme.infoSkyBlueBg)
                        .cornerRadius(14)
                    }
                    .padding(.bottom, 8)

                    GradientButton(title: "Add Appliance") {
                        navState.navigate(to: .addAppliance)
                    }
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
    }
}
