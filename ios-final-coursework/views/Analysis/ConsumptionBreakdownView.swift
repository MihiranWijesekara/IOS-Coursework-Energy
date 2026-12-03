//
//  ConsumptionBreakdownView.swift
//  ios-final-coursework
//

import SwiftUI

public struct ConsumptionBreakdownView: View {
    @EnvironmentObject var navState: AppNavigationState
    @State private var bills: [BillRecord] = []
    @State private var appliances: [ApplianceRecord] = []

    public init() {}

    private var hasBills: Bool { !bills.isEmpty }

    private var calibrationResult: (items: [CalibratedApplianceItem], totalKwh: Double, highest: CalibratedApplianceItem?) {
        let billKwh = bills.first?.totalKWh
        if !appliances.isEmpty {
            let res = ApplianceCalibrationService.shared.calibrateAppliances(appliances: appliances, targetBillKwh: billKwh)
            return (res.items, res.totalKwh, res.highestConsumer)
        } else {
            let total = billKwh ?? 0.0
            let items = ApplianceCalibrationService.defaultCalibratedItems(totalBillKwh: total > 0 ? total : 180.0)
            return (items, total, items.first)
        }
    }

    private var headerSubtitle: String {
        if let latest = bills.first, !latest.billingMonth.isEmpty {
            return "\(latest.billingMonth) · Total consumption"
        }
        return "Current Period · Total consumption"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CustomBackButton(title: "Analysis") {
                navState.navigate(to: .analysis)
            }
            .padding(.top, 12)
            .padding(.bottom, 20)
            .padding(.horizontal, 24)

            if !hasBills {
                emptyStateView
            } else {
                contentScrollView
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .onAppear {
            bills = CoreDataPersistenceRepository.shared.fetchBills(for: navState.email)
            appliances = CoreDataPersistenceRepository.shared.fetchAppliances(for: navState.email)
        }
    }

    private var emptyStateView: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                Text("Consumption\nBreakdown")
                    .font(.largeTitle.weight(.bold))
                    .foregroundColor(EnergyLensTheme.textPrimary)

                VStack(spacing: 16) {
                    Image(systemName: "chart.pie.fill")
                        .font(.largeTitle)
                        .foregroundColor(EnergyLensTheme.accentGreen)
                        .padding(.top, 16)

                    Text("No Bills Imported Yet")
                        .font(.title3.weight(.bold))
                        .foregroundColor(EnergyLensTheme.textPrimary)

                    Text("Import an electricity bill to calibrate your appliances and see their true breakdown against your actual meter reading.")
                        .font(.subheadline)
                        .foregroundColor(EnergyLensTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 16)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .padding(.horizontal, 20)
                .background(EnergyLensTheme.cardBackground)
                .cornerRadius(20)
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))

                GradientButton(title: "Import Electricity Bill") {
                    navState.navigate(to: .selectBillImage)
                }
                .padding(.top, 12)
            }
            .padding(.horizontal, 24)
        }
    }

    private var contentScrollView: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                Text("Consumption\nBreakdown")
                    .font(.largeTitle.weight(.bold))
                    .foregroundColor(EnergyLensTheme.textPrimary)

                VStack(alignment: .leading, spacing: 8) {
                    Text(headerSubtitle)
                        .font(.caption.weight(.medium))
                        .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))

                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(String(format: "%.0f", calibrationResult.totalKwh))
                            .font(.system(size: 48, weight: .bold))
                            .foregroundColor(.white)
                        Text("kWh")
                            .font(.title3)
                            .foregroundColor(.white)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(EnergyLensTheme.cardGradient)
                .cornerRadius(20)
                .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)

                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Calibrated breakdown")
                            .font(.headline)
                            .foregroundColor(EnergyLensTheme.textPrimary)
                        Spacer()
                        Text(hasBills ? "Bill calibrated" : "Estimated")
                            .font(.caption.weight(.medium))
                            .foregroundColor(EnergyLensTheme.accentGreen)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(EnergyLensTheme.mintHighlight)
                            .clipShape(Capsule())
                    }

                    ForEach(calibrationResult.items) { item in
                        let kwhText = String(format: "%.1f kWh", item.calibratedKwh)
                        let percentText = "\(Int(round(item.percentage * 100)))%"
                        Button {
                            navState.selectedAppliance = item.name
                            navState.selectedApplianceId = item.id
                            navState.navigate(to: .applianceDetail)
                        } label: {
                            breakdownRow(
                                name: item.name,
                                value: "\(kwhText) · \(percentText)",
                                percent: CGFloat(item.percentage),
                                color: item.color
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(18)
                .background(EnergyLensTheme.cardBackground)
                .cornerRadius(18)
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))

                Text("Estimates calibrated proportionally to match your \(String(format: "%.0f", calibrationResult.totalKwh)) kWh electricity bill.")
                    .font(.caption)
                    .foregroundColor(EnergyLensTheme.textSecondary)

                if let highest = calibrationResult.highest {
                    Button {
                        navState.selectedAppliance = highest.name
                        navState.selectedApplianceId = highest.id
                        navState.navigate(to: .applianceDetail)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: highest.icon)
                                .font(.title2)
                                .foregroundColor(EnergyLensTheme.accentGreen)
                                .frame(width: 26)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("\(highest.name) details")
                                    .font(.headline)
                                    .foregroundColor(EnergyLensTheme.textPrimary)
                                Text("Largest estimated contribution (\(Int(round(highest.percentage * 100)))%)")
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
                }

                Button {
                    navState.navigate(to: .appliances)
                } label: {
                    Text("Manage Appliances")
                        .font(.headline)
                        .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(EnergyLensTheme.infoSkyBlueBg)
                        .cornerRadius(14)
                }
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 24)
        }
    }

    @ViewBuilder
    private func breakdownRow(name: String, value: String, percent: CGFloat, color: Color) -> some View {
        VStack(spacing: 6) {
            HStack {
                Text(name).font(.subheadline.weight(.medium)).foregroundColor(EnergyLensTheme.textPrimary)
                Spacer()
                Text(value).font(.subheadline.weight(.bold)).foregroundColor(EnergyLensTheme.textPrimary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(EnergyLensTheme.secondarySurface)
                        .frame(height: 6)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(color)
                        .frame(width: max(geo.size.width * percent, 6), height: 6)
                }
            }
            .frame(height: 6)
        }
        .padding(.vertical, 3)
    }
}
