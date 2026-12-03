//
//  BillHistoryView.swift
//  ios-final-coursework
//

import SwiftUI
import Charts

private struct HistoryChartPoint: Identifiable {
    let id = UUID()
    let label: String
    let kwh: Double
}

public struct BillHistoryView: View {
    @EnvironmentObject var navState: AppNavigationState
    @State private var bills: [BillRecord] = []
    @State private var selectedPeriod = 0 // 0: 5 months, 1: Year
    @State private var billToDelete: BillRecord? = nil
    @State private var showDeleteAlert = false

    public init() {}

    private var chartPoints: [HistoryChartPoint] {
        let maxCount = (selectedPeriod == 0) ? 5 : 12
        let slice = Array(bills.prefix(maxCount).reversed())
        let df = DateFormatter()
        df.dateFormat = "MMM"
        return slice.map { b in
            let label: String
            if !b.billingMonth.isEmpty {
                let first = b.billingMonth.components(separatedBy: " ").first ?? b.billingMonth
                label = first.count >= 3 ? String(first.prefix(3)) : b.billingMonth
            } else {
                label = df.string(from: b.actualBillingDate)
            }
            return HistoryChartPoint(label: label, kwh: round(b.totalKWh))
        }
    }

    public var body: some View {
        Group {
            if bills.isEmpty {
                BillHistoryEmptyView()
            } else {
                mainHistoryContent
            }
        }
        .onAppear { reloadBills() }
        .onReceive(NotificationCenter.default.publisher(for: .energyLensDataDidChange)) { _ in
            reloadBills()
        }
    }

    private func reloadBills() {
        bills = CoreDataPersistenceRepository.shared.fetchBills(for: navState.email)
    }

    private var mainHistoryContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                CustomBackButton(title: "Bill Analysis") {
                    navState.navigate(to: .billAnalysis)
                }
                Spacer()
                Button {
                    navState.navigate(to: .selectBillImage)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle.fill")
                        Text("Import")
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(EnergyLensTheme.accentGreen)
                }
            }
            .padding(.top, 12)
            .padding(.bottom, 16)
            .padding(.horizontal, 24)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Bill History")
                        .font(.largeTitle.weight(.bold))
                        .foregroundColor(EnergyLensTheme.textPrimary)

                    HStack(spacing: 0) {
                        periodButton(title: "5 months", index: 0)
                        periodButton(title: "Year", index: 1)
                    }
                    .padding(3)
                    .background(EnergyLensTheme.secondarySurface)
                    .cornerRadius(14)

                    // Swift Charts Trend Card
                    VStack(alignment: .leading, spacing: 10) {
                        Text("— Actual · kWh (with CEB Slab Thresholds)")
                            .font(.caption.weight(.medium))
                            .foregroundColor(.white.opacity(0.85))

                        Chart {
                            ForEach(chartPoints) { pt in
                                AreaMark(
                                    x: .value("Month", pt.label),
                                    y: .value("kWh", pt.kwh)
                                )
                                .foregroundStyle(Color(red: 0.40, green: 0.90, blue: 0.70).opacity(0.2))

                                LineMark(
                                    x: .value("Month", pt.label),
                                    y: .value("kWh", pt.kwh)
                                )
                                .foregroundStyle(Color(red: 0.40, green: 0.90, blue: 0.70))
                                .lineStyle(StrokeStyle(lineWidth: 2.5))

                                PointMark(
                                    x: .value("Month", pt.label),
                                    y: .value("kWh", pt.kwh)
                                )
                                .foregroundStyle(Color(red: 0.40, green: 0.90, blue: 0.70))
                            }

                            RuleMark(y: .value("60 kWh Slab", 60))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                .foregroundStyle(Color.yellow.opacity(0.5))

                            RuleMark(y: .value("90 kWh Slab", 90))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                .foregroundStyle(Color.orange.opacity(0.5))
                        }
                        .chartYAxis {
                            AxisMarks(position: .leading) { _ in
                                AxisValueLabel().foregroundStyle(.white.opacity(0.75))
                                AxisGridLine().foregroundStyle(.white.opacity(0.15))
                            }
                        }
                        .chartXAxis {
                            AxisMarks { _ in
                                AxisValueLabel().foregroundStyle(.white.opacity(0.85))
                            }
                        }
                        .frame(height: 160)
                    }
                    .padding(18)
                    .background(EnergyLensTheme.darkNavyCard)
                    .cornerRadius(18)

                    Text("Monthly electricity trend. Tap any saved bill below to view full details or edit.")
                        .font(.caption)
                        .foregroundColor(EnergyLensTheme.textSecondary)

                    Text("Imported bills (\(bills.count))")
                        .font(.title3.weight(.bold))
                        .foregroundColor(EnergyLensTheme.textPrimary)
                        .padding(.top, 4)

                    VStack(spacing: 10) {
                        ForEach(Array(bills.enumerated()), id: \.element.id) { index, bill in
                            Button {
                                navState.selectedBillId = bill.id
                                navState.navigate(to: .billDetail)
                            } label: {
                                let monthTitle = bill.billingMonth.isEmpty ? BillRecord.formatPeriod(start: bill.periodStart, end: bill.periodEnd) : bill.billingMonth
                                let subtitle = "\(bill.accountNumber.isEmpty ? "" : "A/C: " + bill.accountNumber + " · ")\(Int(round(bill.totalKWh))) kWh · \(bill.currencySymbol) \(String(format: "%.2f", bill.totalAmount))"
                                billRow(
                                    month: monthTitle,
                                    subtitle: subtitle,
                                    provider: bill.providerName,
                                    hasImage: bill.imageData != nil,
                                    isHighlighted: index == 0,
                                    onDelete: {
                                        billToDelete = bill
                                        showDeleteAlert = true
                                    }
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .alert("Delete Electricity Bill?", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                if let b = billToDelete {
                    try? CoreDataPersistenceRepository.shared.deleteBill(id: b.id, userEmail: navState.email)
                    reloadBills()
                    let apps = CoreDataPersistenceRepository.shared.fetchAppliances(for: navState.email)
                    let user = CoreDataPersistenceRepository.shared.findUser(email: navState.email)
                    WidgetDataStore.shared.syncFrom(bills: bills, appliances: apps, user: user)
                    billToDelete = nil
                }
            }
            Button("Cancel", role: .cancel) { billToDelete = nil }
        } message: {
            Text("Are you sure you want to delete this electricity bill from Core Data?")
        }
    }

    private func periodButton(title: String, index: Int) -> some View {
        Button { selectedPeriod = index } label: {
            Text(title)
                .font(.subheadline.weight(selectedPeriod == index ? .semibold : .medium))
                .foregroundColor(selectedPeriod == index ? .white : EnergyLensTheme.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(selectedPeriod == index ? EnergyLensTheme.buttonGradient : LinearGradient(colors: [.clear], startPoint: .top, endPoint: .bottom))
                .cornerRadius(12)
        }
    }

    @ViewBuilder
    private func billRow(
        month: String,
        subtitle: String,
        provider: String,
        hasImage: Bool,
        isHighlighted: Bool,
        onDelete: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "doc.text.fill")
                .font(.title3)
                .foregroundColor(isHighlighted ? EnergyLensTheme.accentGreen : EnergyLensTheme.textMuted)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(month)
                        .font(.subheadline.weight(isHighlighted ? .bold : .medium))
                        .foregroundColor(EnergyLensTheme.textPrimary)

                    Text(provider)
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(EnergyLensTheme.infoSkyBlueBg)
                        .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                        .cornerRadius(4)

                    if hasImage {
                        Image(systemName: "photo.fill")
                            .font(.caption2)
                            .foregroundColor(EnergyLensTheme.accentGreen)
                    }
                }

                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(EnergyLensTheme.textSecondary)
            }

            Spacer()

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.subheadline)
                    .foregroundColor(.red.opacity(0.7))
                    .padding(6)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Delete \(month) bill")

            Image(systemName: "chevron.right")
                .font(.caption.weight(.medium))
                .foregroundColor(EnergyLensTheme.textMuted)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(isHighlighted ? EnergyLensTheme.mintHighlight : EnergyLensTheme.cardBackground)
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(isHighlighted ? Color.clear : EnergyLensTheme.borderSubtle, lineWidth: 1)
        )
    }
}
