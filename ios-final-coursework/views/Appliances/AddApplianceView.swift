//
//  AddApplianceView.swift
//  ios-final-coursework
//

import SwiftUI

public struct AddApplianceView: View {
    @EnvironmentObject var navState: AppNavigationState
    @State private var vm = AppliancesViewModel()
    @State private var showAlert = false
    @State private var alertMessage = ""
    @State private var applianceToEdit: ApplianceRecord?

    private let onSave: (() -> Void)?

    @State private var applianceName: String = ""
    @State private var applianceBrandName: String = ""
    @State private var category: String = "Select a category"
    @State private var customCategory: String = ""
    @State private var powerRating: String = ""
    @State private var hoursPerDay: String = ""
    @State private var quantity: Int = 1
    @State private var usageMode: String = "Select a usage mode"
    @State private var daysPerWeek: Int = 1

    let categories = ["Cooling", "Refrigeration", "Ventilation", "Entertainment", "Cleaning", "Lighting", "Cooking", "Other"]
    let usageModes = ["All day", "Weekly"]
    let weeklyDays = Array(1...7)

    public init(appliance: ApplianceRecord? = nil, onSave: (() -> Void)? = nil) {
        self.onSave = onSave
        self._applianceToEdit = State(initialValue: appliance)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CustomBackButton(title: "Appliances") {
                navState.navigate(to: .appliances)
            }
            .padding(.top, 12)
            .padding(.bottom, 16)
            .padding(.horizontal, 24)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(applianceToEdit == nil ? "Add Appliance" : "Edit Appliance")
                            .font(.title2.weight(.bold))
                            .foregroundColor(.white)
                        Text("A few details help refine your estimates.")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.92))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(EnergyLensTheme.cardGradient)
                    .cornerRadius(18)
                    .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)

                    VStack(alignment: .leading, spacing: 14) {
                        formTextField(label: "Appliance name", text: $applianceName)
                        Divider().background(EnergyLensTheme.fieldBorder)
                        formTextField(label: "Appliance Brand name", text: $applianceBrandName)
                        Divider().background(EnergyLensTheme.fieldBorder)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Category").font(.caption).foregroundColor(EnergyLensTheme.textSecondary)
                            Menu {
                                ForEach(categories, id: \.self) { cat in
                                    Button(cat) {
                                        category = cat
                                        if cat != "Other" { customCategory = "" }
                                    }
                                }
                            } label: {
                                HStack {
                                    Text(category)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                                    Spacer()
                                    Image(systemName: "chevron.down")
                                        .font(.caption.weight(.semibold))
                                        .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(EnergyLensTheme.infoSkyBlueBg)
                                .cornerRadius(10)
                            }

                            if category == "Other" {
                                formTextField(label: "Custom category", text: $customCategory)
                            }
                        }

                        Divider().background(EnergyLensTheme.fieldBorder)

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Power rating (Watts)").font(.caption).foregroundColor(EnergyLensTheme.textSecondary)
                            TextField("e.g. 1200", text: $powerRating)
                                .keyboardType(.numberPad)
                                .font(.body)
                                .foregroundColor(EnergyLensTheme.textPrimary)
                        }

                        Divider().background(EnergyLensTheme.fieldBorder)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Usage Mode").font(.caption).foregroundColor(EnergyLensTheme.textSecondary)
                            Menu {
                                ForEach(usageModes, id: \.self) { mode in
                                    Button(mode) { usageMode = mode }
                                }
                            } label: {
                                HStack {
                                    Text(usageMode)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                                    Spacer()
                                    Image(systemName: "chevron.down")
                                        .font(.caption.weight(.semibold))
                                        .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(EnergyLensTheme.infoSkyBlueBg)
                                .cornerRadius(10)
                            }

                            if usageMode == "Weekly" {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Days per week").font(.caption).foregroundColor(EnergyLensTheme.textSecondary)
                                    Menu {
                                        ForEach(weeklyDays, id: \.self) { day in
                                            Button("\(day)") { daysPerWeek = day }
                                        }
                                    } label: {
                                        HStack {
                                            Text("\(daysPerWeek)").font(.body).foregroundColor(EnergyLensTheme.textPrimary)
                                            Spacer()
                                            Image(systemName: "chevron.down").font(.caption).foregroundColor(EnergyLensTheme.textSecondary)
                                        }
                                        .padding(.bottom, 4)
                                    }
                                    Divider().background(EnergyLensTheme.fieldBorder)
                                }
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text("Hours per day (0.1 – 24)").font(.caption).foregroundColor(EnergyLensTheme.textSecondary)
                                TextField("e.g. 6", text: $hoursPerDay)
                                    .keyboardType(.decimalPad)
                                    .font(.body)
                                    .foregroundColor(EnergyLensTheme.textPrimary)
                            }
                        }
                    }
                    .padding(18)
                    .background(EnergyLensTheme.cardBackground)
                    .cornerRadius(16)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))

                    HStack {
                        Text("Quantity")
                            .font(.body.weight(.medium))
                            .foregroundColor(EnergyLensTheme.textPrimary)
                        Spacer()
                        HStack(spacing: 12) {
                            Button { if quantity > 1 { quantity -= 1 } } label: {
                                Image(systemName: "minus")
                                    .font(.caption.weight(.bold))
                                    .foregroundColor(EnergyLensTheme.textSecondary)
                                    .frame(width: 32, height: 32)
                                    .background(EnergyLensTheme.secondarySurface)
                                    .cornerRadius(8)
                            }
                            Text("\(quantity)")
                                .font(.headline)
                                .foregroundColor(EnergyLensTheme.textPrimary)
                                .frame(minWidth: 20)
                            Button { quantity += 1 } label: {
                                Image(systemName: "plus")
                                    .font(.caption.weight(.bold))
                                    .foregroundColor(.white)
                                    .frame(width: 32, height: 32)
                                    .background(EnergyLensTheme.accentGreen)
                                    .cornerRadius(8)
                            }
                        }
                    }
                    .padding(18)
                    .background(EnergyLensTheme.cardBackground)
                    .cornerRadius(16)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))

                    Text("Use the wattage printed on the appliance. Daily usage must be between 0.1 and 24 hours.")
                        .font(.caption)
                        .foregroundColor(EnergyLensTheme.textSecondary)
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(EnergyLensTheme.infoSkyBlueBg)
                        .cornerRadius(14)

                    GradientButton(title: "Save Appliance") { saveAppliance() }
                        .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .onAppear {
            if let appliance = applianceToEdit {
                applianceName = appliance.name
                applianceBrandName = appliance.brand ?? ""
                category = appliance.category ?? "Select a category"
                powerRating = "\(appliance.powerW)"
                hoursPerDay = "\(appliance.hoursPerDay)"
                quantity = appliance.quantity
                usageMode = appliance.usageMode
                daysPerWeek = appliance.daysPerWeek ?? 1
            }
        }
        .alert("Appliance", isPresented: $showAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }

    private func formTextField(label: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.caption).foregroundColor(EnergyLensTheme.textSecondary)
            TextField(label, text: text).font(.body).foregroundColor(EnergyLensTheme.textPrimary)
        }
    }

    private func saveAppliance() {
        let trimmedName = applianceName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            alertMessage = "Please add the appliance name."
            showAlert = true
            return
        }

        let cleanedPower = powerRating.filter(\.isNumber)
        guard let powerValue = Int(cleanedPower), powerValue > 0 else {
            alertMessage = "Power rating must be a valid number greater than zero."
            showAlert = true
            return
        }

        guard let hoursValue = Double(hoursPerDay.trimmingCharacters(in: .whitespacesAndNewlines)),
              hoursValue > 0, hoursValue <= 24.0 else {
            alertMessage = "Hours per day must be between 0.1 and 24 hours."
            showAlert = true
            return
        }

        let finalUsageMode = usageMode == "Weekly" ? "Weekly" : "All day"
        let finalDaysPerWeek = finalUsageMode == "Weekly" ? min(max(1, daysPerWeek), 7) : nil
        let finalCategory = category == "Other"
            ? (customCategory.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Other" : customCategory)
            : (category == "Select a category" ? "Other" : category)

        let record = ApplianceRecord(
            id: applianceToEdit?.id ?? UUID(),
            userEmail: navState.email,
            name: trimmedName,
            brand: applianceBrandName.trimmedNilIfEmpty,
            category: finalCategory,
            powerW: powerValue,
            quantity: quantity,
            hoursPerDay: hoursValue,
            usageMode: finalUsageMode,
            daysPerWeek: finalDaysPerWeek
        )

        do {
            try vm.saveAppliance(record)
            if let onSave {
                onSave()
            } else {
                navState.navigate(to: .appliances)
            }
        } catch {
            alertMessage = "Unable to save appliance: \(error.localizedDescription)"
            showAlert = true
        }
    }
}
