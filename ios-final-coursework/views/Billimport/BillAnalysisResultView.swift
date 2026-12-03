//
//  BillAnalysisResultView.swift
//  ios-final-coursework
//

import SwiftUI
import Charts

private struct BillTrendPoint: Identifiable {
    let id = UUID()
    let month: String
    let kwh: Double
}

public struct BillAnalysisResultView: View {
    @EnvironmentObject var navState: AppNavigationState
    @State private var bills: [BillRecord] = []

    public init() {}

    private var activeBill: (periodText: String, kwh: Double, amountText: String, comparisonText: String, isIncrease: Bool) {
        guard let latest = bills.first else {
            return ("No bill imported", 0, "Rs. 0.00", "No billing history", false)
        }
        let period = latest.billingMonth.isEmpty ? "Current Billing Period" : latest.billingMonth
        let amount = "\(latest.currencySymbol) \(String(format: "%.2f", latest.effectiveMonthlyAmount))"

        var comparison = "Latest imported bill"
        var isIncrease = false
        if bills.count > 1 {
            let previous = bills[1]
            if previous.totalKWh > 0 {
                let diff = latest.totalKWh - previous.totalKWh
                let pct = (diff / previous.totalKWh) * 100
                isIncrease = diff > 0
                let arrow = isIncrease ? "↑" : "↓"
                let prevMonth = previous.billingMonth.isEmpty ? "previous bill" : previous.billingMonth
                comparison = "\(arrow) \(String(format: "%.1f", abs(pct)))% vs \(prevMonth)"
            }
        }
        return (period, latest.totalKWh, amount, comparison, isIncrease)
    }

    private var trendPoints: [BillTrendPoint] {
        let recent = Array(bills.prefix(6).reversed())
        let df = DateFormatter()
        df.dateFormat = "MMM"
        return recent.map { b in
            let label: String
            if !b.billingMonth.isEmpty {
                let first = b.billingMonth.components(separatedBy: " ").first ?? b.billingMonth
                label = first.count >= 3 ? String(first.prefix(3)) : b.billingMonth
            } else {
                label = df.string(from: b.actualBillingDate)
            }
            return BillTrendPoint(month: label, kwh: round(b.totalKWh))
        }
    }

    private var captionText: String {
        if trendPoints.isEmpty { return "Import electricity bills to view your historical consumption trend." }
        if trendPoints.count == 1 {
            return "Recorded usage: \(Int(trendPoints[0].kwh)) kWh in \(trendPoints[0].month). Import additional bills to compare trends."
        }
        let vals = trendPoints.map(\.kwh)
        let minVal = vals.min() ?? 0
        let maxVal = vals.max() ?? 0
        let avgVal = vals.reduce(0, +) / Double(vals.count)
        return "History summary: Min \(Int(minVal)) kWh · Max \(Int(maxVal)) kWh · Avg \(Int(avgVal)) kWh across \(vals.count) billing periods."
    }

    private var shareReportText: String {
        "EnergyLens Monthly Report — \(activeBill.periodText): \(Int(round(activeBill.kwh))) kWh (\(activeBill.amountText)), \(activeBill.comparisonText)."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                CustomBackButton(title: "Done") {
                    navState.navigateBack()
                }
                Spacer()
                ShareLink(item: shareReportText) {
                    Label("Share", systemImage: "square.and.arrow.up")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(EnergyLensTheme.accentGreen)
                }
            }
            .padding(.top, 12)
            .padding(.bottom, 20)
            .padding(.horizontal, 24)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Bill Analysis Result")
                        .font(.largeTitle.weight(.bold))
                        .foregroundColor(EnergyLensTheme.textPrimary)

                    // Main Highlight Card
                    VStack(alignment: .leading, spacing: 12) {
                        Text(activeBill.periodText)
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))

                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(String(format: "%.0f", activeBill.kwh))
                                .font(.system(size: 52, weight: .bold))
                                .foregroundColor(.white)
                            Text("kWh")
                                .font(.title2)
                                .foregroundColor(.white)
                        }

                        Text(activeBill.amountText)
                            .font(.title2.weight(.bold))
                            .foregroundColor(.white)

                        HStack(spacing: 10) {
                            Image(systemName: activeBill.isIncrease ? "exclamationmark.triangle" : "arrow.down.circle")
                                .font(.headline.weight(.semibold))
                                .foregroundColor(activeBill.isIncrease ? EnergyLensTheme.alertYellowText : EnergyLensTheme.accentGreen)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(activeBill.comparisonText)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(activeBill.isIncrease ? EnergyLensTheme.alertYellowText : EnergyLensTheme.accentGreen)

                                Text("Based on your imported billing history")
                                    .font(.caption)
                                    .foregroundColor(EnergyLensTheme.textSecondary)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 10)
                        .padding(.horizontal, 14)
                        .background(activeBill.isIncrease ? EnergyLensTheme.alertYellowBg : EnergyLensTheme.mintHighlight)
                        .cornerRadius(12)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(EnergyLensTheme.cardGradient)
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)

                    // CEB Tariff Cliff Insight Banner
                    if let cliff = CEBTariffCalculator.tariffCliffInsight(for: activeBill.kwh) {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "bolt.badge.checkmark")
                                .font(.title3)
                                .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("CEB Tariff Cliff Insight")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                                Text("Current tier: \(cliff.currentSlabLabel). Saving \(Int(ceil(cliff.kwhToDrop))) kWh drops your household below the \(cliff.threshold) kWh slab.")
                                    .font(.caption)
                                    .foregroundColor(EnergyLensTheme.textSecondary)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(EnergyLensTheme.infoSkyBlueBg)
                        .cornerRadius(14)
                    }

                    // Consumption Trend (Swift Charts)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Consumption trend")
                            .font(.title3.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textPrimary)

                        Chart {
                            ForEach(trendPoints) { pt in
                                AreaMark(x: .value("Month", pt.month), y: .value("kWh", pt.kwh))
                                    .foregroundStyle(EnergyLensTheme.accentGreen.opacity(0.18))
                                LineMark(x: .value("Month", pt.month), y: .value("kWh", pt.kwh))
                                    .foregroundStyle(EnergyLensTheme.accentGreen)
                                    .lineStyle(StrokeStyle(lineWidth: 2.5))
                                PointMark(x: .value("Month", pt.month), y: .value("kWh", pt.kwh))
                                    .foregroundStyle(EnergyLensTheme.accentGreen)
                            }
                            RuleMark(y: .value("60 kWh Slab", 60))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                .foregroundStyle(.orange.opacity(0.6))
                            RuleMark(y: .value("90 kWh Slab", 90))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                .foregroundStyle(.red.opacity(0.5))
                        }
                        .frame(height: 160)
                        .padding(12)
                        .background(EnergyLensTheme.cardBackground)
                        .cornerRadius(14)
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))

                        Text(captionText)
                            .font(.caption)
                            .foregroundColor(EnergyLensTheme.textSecondary)
                            .lineSpacing(2)
                    }

                    Text("Your imported bill is ready. Explore the estimated contribution of each appliance in Detailed Analysis.")
                        .font(.caption)
                        .foregroundColor(EnergyLensTheme.textSecondary)

                    GradientButton(title: "View Detailed Analysis") {
                        navState.navigate(to: .consumptionBreakdown)
                    }
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .onAppear {
            bills = CoreDataPersistenceRepository.shared.fetchBills(for: navState.email)
        }
    }
}
