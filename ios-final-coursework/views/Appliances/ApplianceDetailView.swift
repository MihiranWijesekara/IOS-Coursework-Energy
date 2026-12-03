//
//  ApplianceDetailView.swift
//  ios-final-coursework
//

import SwiftUI

public struct ApplianceDetailView: View {
    @EnvironmentObject var navState: AppNavigationState
    @State private var vm = AppliancesViewModel()

    public let applianceId: UUID?

    @State private var appliance: ApplianceRecord?
    @State private var isEditing = false
    @State private var editWattageText: String = ""
    @State private var editHours: Double = 6.0
    @State private var showDeleteConfirmation = false

    public init(applianceId: UUID? = nil) {
        self.applianceId = applianceId
    }

    private var currencySymbol: String {
        vm.bills.first?.currencySymbol ?? "Rs."
    }

    private var effectiveTariffRate: Double {
        if let bill = vm.bills.first, bill.totalKWh > 0, bill.effectiveMonthlyAmount > 0 {
            return bill.effectiveMonthlyAmount / bill.totalKWh
        }
        return currencySymbol == "$" ? 0.288 : 30.0
    }

    private var calibratedData: (calibratedKwh: Double, percentage: Double, totalBillKwh: Double, monthlyCost: Double) {
        let billKwh = vm.bills.first?.totalKWh ?? vm.appliances.reduce(0.0) { $0 + $1.estimatedMonthlyKwh }
        if let app = appliance {
            let item = ApplianceCalibrationService.shared.calibrateSingleAppliance(
                appliance: app,
                allAppliances: vm.appliances,
                targetBillKwh: billKwh
            )
            return (item.calibratedKwh, item.percentage, billKwh, item.calibratedKwh * effectiveTariffRate)
        } else {
            let kwh = billKwh * 0.40
            return (kwh, 0.40, billKwh, kwh * effectiveTariffRate)
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                CustomBackButton(title: "Appliances") { navState.navigateBack() }
                Spacer()
                Button {
                    if let app = appliance {
                        editWattageText = "\(app.powerW)"
                        editHours = app.hoursPerDay
                        isEditing = true
                    }
                } label: {
                    Text("Edit")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(EnergyLensTheme.accentGreen)
                }
            }
            .padding(.top, 12)
            .padding(.bottom, 16)
            .padding(.horizontal, 24)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 12) {
                        if let app = appliance {
                            Image(systemName: app.iconName)
                                .font(.title2)
                                .foregroundColor(EnergyLensTheme.accentGreen)
                                .frame(width: 44, height: 44)
                                .background(EnergyLensTheme.mintHighlight)
                                .clipShape(Circle())
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text(appliance?.name ?? "Appliance Details")
                                .font(.title.weight(.bold))
                                .foregroundColor(EnergyLensTheme.textPrimary)

                            if let cat = appliance?.category, !cat.isEmpty {
                                Text(cat)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundColor(EnergyLensTheme.textSecondary)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Estimated Monthly Contribution")
                                .font(.caption.weight(.medium))
                                .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                            Spacer()
                            Text(vm.bills.isEmpty ? "Estimated" : "Calibrated")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.white.opacity(0.18))
                                .foregroundColor(.white)
                                .clipShape(Capsule())
                        }

                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(String(format: "%.0f", calibratedData.calibratedKwh))
                                .font(.system(size: 52, weight: .bold))
                                .foregroundColor(.white)
                            Text("kWh")
                                .font(.title3)
                                .foregroundColor(.white)
                        }

                        HStack {
                            Text(vm.bills.isEmpty ? "Based on nameplate rating" : "Calibrated to your \(String(format: "%.0f", calibratedData.totalBillKwh)) kWh bill")
                                .font(.caption)
                                .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                            Spacer()
                            Text(String(format: "≈ \(currencySymbol) %.0f/mo", calibratedData.monthlyCost))
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(EnergyLensTheme.cardGradient)
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)

                    VStack(spacing: 8) {
                        HStack {
                            Text("Share of monthly consumption")
                                .font(.subheadline.weight(.medium))
                                .foregroundColor(EnergyLensTheme.textPrimary)
                            Spacer()
                            Text(String(format: "%.0f%%", calibratedData.percentage * 100))
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(EnergyLensTheme.accentGreen)
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(EnergyLensTheme.secondarySurface)
                                    .frame(height: 6)
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(EnergyLensTheme.accentGreen)
                                    .frame(width: max(geo.size.width * CGFloat(calibratedData.percentage), 6), height: 6)
                            }
                        }
                        .frame(height: 6)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Appliance Profile").font(.headline).foregroundColor(EnergyLensTheme.textPrimary)
                            Spacer()
                            Button("Edit Specs") {
                                if let app = appliance {
                                    editWattageText = "\(app.powerW)"
                                    editHours = app.hoursPerDay
                                    isEditing = true
                                }
                            }
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(EnergyLensTheme.accentGreen)
                        }

                        VStack(spacing: 12) {
                            if let brand = appliance?.brand, !brand.isEmpty {
                                profileRow(label: "Brand / Model", value: brand)
                                Divider().background(EnergyLensTheme.fieldBorder)
                            }
                            profileRow(label: "Nameplate Power", value: "\(appliance?.powerW ?? 1200) W")
                            Divider().background(EnergyLensTheme.fieldBorder)
                            profileRow(label: "Daily Usage", value: "\(String(format: "%.1f", appliance?.hoursPerDay ?? 6.0)) h/day")
                            Divider().background(EnergyLensTheme.fieldBorder)
                            profileRow(label: "Quantity", value: "\(appliance?.quantity ?? 1) unit")
                            Divider().background(EnergyLensTheme.fieldBorder)
                            profileRow(label: "Usage Mode", value: appliance?.usageMode ?? "All day")
                            if appliance?.usageMode == "Weekly" {
                                Divider().background(EnergyLensTheme.fieldBorder)
                                profileRow(label: "Days per Week", value: "\(appliance?.daysPerWeek ?? 1) days")
                            }
                            Divider().background(EnergyLensTheme.fieldBorder)
                            profileRow(label: "Estimated Monthly", value: String(format: "%.1f kWh", appliance?.estimatedMonthlyKwh ?? 72.0))
                        }
                        .padding(18)
                        .background(EnergyLensTheme.cardBackground)
                        .cornerRadius(16)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))
                    }

                    let currentHours = appliance?.hoursPerDay ?? 6.0
                    let targetHours = max(1.0, currentHours - 2.0)
                    let appName = appliance?.name ?? "Air Conditioner"
                    Text("Try reducing daily \(appName) usage from \(String(format: "%.0f", currentHours)) to \(String(format: "%.0f", targetHours)) hours in the savings simulator.")
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(EnergyLensTheme.infoSkyBlueBg)
                        .cornerRadius(14)

                    VStack(spacing: 12) {
                        GradientButton(title: "Open Energy Saving Simulator") {
                            if let app = appliance {
                                navState.selectedAppliance = app.name
                                navState.selectedApplianceId = app.id
                                navState.currentAcHours = app.hoursPerDay
                                navState.simulationHours = targetHours
                            }
                            navState.navigate(to: .savingsSimulator)
                        }

                        Button { showDeleteConfirmation = true } label: {
                            HStack {
                                Image(systemName: "trash")
                                Text("Delete Appliance")
                            }
                            .font(.headline)
                            .foregroundColor(.red)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.red.opacity(0.08))
                            .cornerRadius(14)
                        }
                    }
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .onAppear { loadAppliance() }
        .confirmationDialog("Delete Appliance", isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
            Button("Delete \(appliance?.name ?? "Appliance")", role: .destructive) { performDelete() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to delete this appliance from Core Data?")
        }
        .sheet(isPresented: $isEditing) {
            editSheetContent
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }

    private var editSheetContent: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                Text("Edit \(appliance?.name ?? "Appliance")")
                    .font(.title3.weight(.bold))
                    .foregroundColor(EnergyLensTheme.textPrimary)
                    .padding(.top, 10)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Nameplate Power (Watts)")
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(EnergyLensTheme.textSecondary)

                    TextField("Wattage (e.g. 1200)", text: $editWattageText)
                        .keyboardType(.numberPad)
                        .padding(14)
                        .background(EnergyLensTheme.secondarySurface)
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(EnergyLensTheme.fieldBorder, lineWidth: 1))
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Daily Usage").font(.subheadline.weight(.medium)).foregroundColor(EnergyLensTheme.textSecondary)
                        Spacer()
                        Text("\(String(format: "%.1f", editHours)) hours/day").font(.subheadline.weight(.bold)).foregroundColor(EnergyLensTheme.accentGreen)
                    }
                    Slider(value: $editHours, in: 0.5...24.0, step: 0.5)
                        .tint(EnergyLensTheme.accentGreen)
                }

                Spacer()

                GradientButton(title: "Save Changes") {
                    saveEdits()
                    isEditing = false
                }
                .padding(.bottom, 16)
            }
            .padding(.horizontal, 24)
            .navigationTitle("Edit Appliance")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { isEditing = false } }
            }
        }
    }

    private func saveEdits() {
        guard var app = appliance else { return }
        if let newW = Int(editWattageText), newW > 0 {
            app.powerW = newW
        }
        app.hoursPerDay = editHours
        try? vm.saveAppliance(app)
        appliance = app
    }

    private func performDelete() {
        guard let app = appliance else { navState.navigateBack(); return }
        try? vm.deleteAppliance(id: app.id, userEmail: navState.email)
        navState.selectedApplianceId = nil
        navState.navigateBack()
    }

    private func loadAppliance() {
        vm.load(userEmail: navState.email)
        let targetId = applianceId ?? navState.selectedApplianceId
        if let id = targetId, let found = vm.appliances.first(where: { $0.id == id }) {
            appliance = found
        } else if let match = vm.appliances.first(where: { $0.name.lowercased() == navState.selectedAppliance.lowercased() }) {
            appliance = match
        } else {
            appliance = vm.appliances.first
        }
    }

    @ViewBuilder
    private func profileRow(label: String, value: String) -> some View {
        HStack {
            Text(label).font(.subheadline).foregroundColor(EnergyLensTheme.textSecondary)
            Spacer()
            Text(value).font(.subheadline.weight(.semibold)).foregroundColor(EnergyLensTheme.textPrimary)
        }
    }
}
