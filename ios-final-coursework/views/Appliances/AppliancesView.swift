//
//  AppliancesView.swift
//  ios-final-coursework
//

import SwiftUI

public struct AppliancesView: View {
    @EnvironmentObject var navState: AppNavigationState
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var vm = AppliancesViewModel()

    public init() {}

    private var gridColumns: [GridItem] {
        horizontalSizeClass == .regular
            ? [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]
            : [GridItem(.flexible())]
    }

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

                    HStack {
                        Text("Household profiles")
                            .font(.title3.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textPrimary)

                        Spacer()

                        if vm.appliances.isEmpty {
                            Button("Load Samples") {
                                try? vm.seedDefaults(userEmail: navState.email)
                            }
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(EnergyLensTheme.accentGreen)
                        }
                    }

                    if vm.appliances.isEmpty {
                        VStack(spacing: 12) {
                            applianceItem(
                                icon: "powerplug",
                                iconBg: Color(red: 0.12, green: 0.52, blue: 0.65),
                                name: "No saved appliances",
                                specs: "Add an appliance or load standard household samples",
                                kwhBadge: nil
                            )

                            Button {
                                try? vm.seedDefaults(userEmail: navState.email)
                            } label: {
                                HStack {
                                    Image(systemName: "sparkles")
                                    Text("Load Standard Coursework Appliances")
                                }
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(EnergyLensTheme.infoSkyBlueBg)
                                .cornerRadius(12)
                            }
                        }
                    } else {
                        let targetKwh = vm.bills.first?.totalKWh
                        LazyVGrid(columns: gridColumns, spacing: 12) {
                            ForEach(vm.appliances) { appliance in
                                let cal = ApplianceCalibrationService.shared.calibrateSingleAppliance(
                                    appliance: appliance,
                                    allAppliances: vm.appliances,
                                    targetBillKwh: targetKwh
                                )
                                let badgeText = "\(Int(round(cal.calibratedKwh))) kWh"

                                Button {
                                    navState.selectedAppliance = appliance.name
                                    navState.selectedApplianceId = appliance.id
                                    navState.navigate(to: .applianceDetail)
                                } label: {
                                    applianceItem(
                                        icon: applianceIcon(for: appliance.category ?? appliance.name),
                                        iconBg: applianceColor(for: appliance.category ?? appliance.name),
                                        name: appliance.name,
                                        specs: specText(for: appliance),
                                        kwhBadge: badgeText
                                    )
                                }
                            }
                        }
                    }

                    Text("Power ratings are nameplate values. Your bill and these profiles help calibrate estimated consumption.")
                        .font(.caption)
                        .foregroundColor(EnergyLensTheme.textSecondary)
                        .lineSpacing(3)
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(EnergyLensTheme.infoSkyBlueBg)
                        .cornerRadius(14)

                    GradientButton(title: "Add Appliance") {
                        navState.navigate(to: .addAppliance)
                    }
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .onAppear { vm.load(userEmail: navState.email) }
        .onReceive(NotificationCenter.default.publisher(for: .energyLensDataDidChange)) { _ in
            vm.load(userEmail: navState.email)
        }
    }

    private func specText(for appliance: ApplianceRecord) -> String {
        let usageText = appliance.usageMode == "Weekly"
            ? "\(appliance.hoursPerDay) h/day · \(appliance.daysPerWeek ?? 1) day/week"
            : "\(appliance.hoursPerDay) h/day · All day"
        return "\(appliance.powerW) W · \(usageText) · \(appliance.quantity) unit"
    }

    private func applianceIcon(for category: String) -> String {
        ApplianceCalibrationService.shared.iconForCategory(category)
    }

    private func applianceColor(for category: String) -> Color {
        switch category.lowercased() {
        case "cooling": return Color(red: 0.12, green: 0.52, blue: 0.65)
        case "refrigeration": return Color(red: 0.90, green: 0.50, blue: 0.20)
        case "ventilation": return Color(red: 0.15, green: 0.60, blue: 0.35)
        case "entertainment": return Color(red: 0.50, green: 0.35, blue: 0.75)
        case "cleaning": return Color(red: 0.20, green: 0.50, blue: 0.70)
        case "lighting": return Color(red: 0.75, green: 0.65, blue: 0.30)
        case "cooking": return Color(red: 0.85, green: 0.35, blue: 0.30)
        default: return Color(red: 0.12, green: 0.52, blue: 0.65)
        }
    }

    @ViewBuilder
    private func applianceItem(icon: String, iconBg: Color, name: String, specs: String, kwhBadge: String? = nil) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(iconBg)
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.headline.weight(.semibold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(name)
                    .font(.headline)
                    .foregroundColor(EnergyLensTheme.textPrimary)
                Text(specs)
                    .font(.caption)
                    .foregroundColor(EnergyLensTheme.textSecondary)
            }

            Spacer()

            if let badge = kwhBadge {
                Text(badge)
                    .font(.caption.weight(.bold))
                    .foregroundColor(EnergyLensTheme.accentGreen)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(EnergyLensTheme.mintHighlight)
                    .clipShape(Capsule())
            }

            Image(systemName: "chevron.right")
                .font(.caption.weight(.medium))
                .foregroundColor(EnergyLensTheme.textMuted)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 16)
        .background(EnergyLensTheme.cardBackground)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))
    }
}
