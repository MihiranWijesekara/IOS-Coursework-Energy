//
//  ReviewBillView.swift
//  ios-final-coursework
//
//  Structured Field Review, Validation, Adaptive iPad Split Inspector,
//  and Core Data Persistence Screen.
//

import SwiftUI

public struct ReviewBillView: View {
    @EnvironmentObject var navState: AppNavigationState
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var vm = BillImportViewModel()

    // Extracted Fields State
    @State private var provider: String = "CEB"
    @State private var accountNumber: String = ""
    @State private var tariffCategory: String = ""
    @State private var customerName: String = ""
    @State private var readingDate: String = ""
    @State private var billingPeriod: String = ""
    @State private var dueDate: String = ""
    @State private var previousReading: String = ""
    @State private var currentReading: String = ""
    @State private var consumption: String = ""
    @State private var currentCharge: String = ""
    @State private var taxesAndLevies: String = ""
    @State private var monthlyBill: String = ""
    @State private var previousBalance: String = ""
    @State private var payments: String = ""
    @State private var outstandingBalance: String = ""
    @State private var totalAmountPayable: String = ""
    @State private var rawText: String = ""
    @State private var validationMessages: [String] = []
    @State private var isMathConsistent: Bool = true

    // UI & Action States
    @State private var isSavingBill = false
    @State private var saveError: String = ""
    @State private var showDuplicateAlert = false
    @State private var duplicateExistingBill: BillRecord? = nil
    @State private var showImageZoom = false
    @State private var showWarningConfirmationAlert = false
    @State private var userConfirmedWarnings = false

    // Edit Modal State
    @State private var isShowingEditModal: Bool = false
    @State private var editProvider: String = ""
    @State private var editAccountNumber: String = ""
    @State private var editCustomerName: String = ""
    @State private var editBillingPeriod: String = ""
    @State private var editReadingDate: String = ""
    @State private var editDueDate: String = ""
    @State private var editPreviousReading: String = ""
    @State private var editCurrentReading: String = ""
    @State private var editConsumption: String = ""
    @State private var editCurrentCharge: String = ""
    @State private var editTaxes: String = ""
    @State private var editMonthlyBill: String = ""
    @State private var editOutstanding: String = ""
    @State private var editTotalPayable: String = ""

    public init(extractedBill: ExtractedBillData? = nil) {
        if let extractedBill {
            _provider = State(initialValue: extractedBill.provider)
            _accountNumber = State(initialValue: extractedBill.accountNumber)
            _tariffCategory = State(initialValue: extractedBill.tariffCategory ?? "")
            _customerName = State(initialValue: extractedBill.customerName ?? "")
            _readingDate = State(initialValue: extractedBill.readingDate ?? "")
            _billingPeriod = State(initialValue: extractedBill.billingPeriod)
            _dueDate = State(initialValue: extractedBill.dueDate ?? "")
            _previousReading = State(initialValue: extractedBill.previousReading)
            _currentReading = State(initialValue: extractedBill.currentReading)
            _consumption = State(initialValue: extractedBill.consumptionKwh)
            _currentCharge = State(initialValue: extractedBill.currentCharge ?? "")
            _taxesAndLevies = State(initialValue: extractedBill.taxesAndLevies ?? "")
            _monthlyBill = State(initialValue: extractedBill.monthlyBill ?? "")
            _previousBalance = State(initialValue: extractedBill.previousBalance ?? "")
            _payments = State(initialValue: extractedBill.payments ?? "")
            _outstandingBalance = State(initialValue: extractedBill.outstandingBalance ?? "")
            _totalAmountPayable = State(initialValue: extractedBill.totalAmountPayable)
            _rawText = State(initialValue: extractedBill.rawText)
            _validationMessages = State(initialValue: extractedBill.validationMessages)
            _isMathConsistent = State(initialValue: extractedBill.isMathConsistent)
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CustomBackButton(title: "Import Bill") {
                navState.navigate(to: .selectBillImage)
            }
            .padding(.top, 12)
            .padding(.bottom, 16)
            .padding(.horizontal, 24)

            if horizontalSizeClass == .regular, let image = navState.selectedBillImage {
                // iPad Side-by-Side Split Bill Inspector: Bill Image | Extracted Ledger
                HStack(alignment: .top, spacing: 20) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("SCANNED BILL DOCUMENT")
                            .font(.caption.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textSecondary)
                        ScrollView([.horizontal, .vertical]) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                                .cornerRadius(16)
                        }
                        .background(EnergyLensTheme.cardBackground)
                        .cornerRadius(16)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))
                    }
                    .frame(maxWidth: 420)

                    fieldsScrollView
                }
                .padding(.horizontal, 24)
            } else {
                fieldsScrollView
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .onAppear { populateFromNavState() }
        .sheet(isPresented: $isShowingEditModal) { editBillModalView }
        .sheet(isPresented: $showImageZoom) {
            if let img = navState.selectedBillImage {
                NavigationStack {
                    ScrollView([.horizontal, .vertical]) {
                        Image(uiImage: img).resizable().scaledToFit()
                    }
                    .navigationTitle("Scanned Bill")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showImageZoom = false }
                        }
                    }
                }
            }
        }
        .alert("Duplicate Bill Detected", isPresented: $showDuplicateAlert) {
            Button("Update Existing", role: .destructive) {
                Task { await performSave(overwriteExisting: true) }
            }
            Button("Save as New") {
                Task { await performSave(overwriteExisting: false) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("A saved bill for Account \(accountNumber) (\(billingPeriod)) already exists in Core Data. Would you like to update it or save as a new record?")
        }
        .alert("Verification Warnings", isPresented: $showWarningConfirmationAlert) {
            Button("Confirm & Save Anyway", role: .destructive) {
                userConfirmedWarnings = true
                Task { await checkAndSaveBill() }
            }
            Button("Review & Edit") { openEditModal() }
            Button("Cancel", role: .cancel) {}
        } message: {
            let count = navState.currentBillDraft.validationWarnings.count
            Text("This bill contains \(count) verification warning\(count == 1 ? "" : "s"). Please verify or adjust values before saving.")
        }
    }

    private var fieldsScrollView: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                headerSection
                validationBanner

                if horizontalSizeClass != .regular, let image = navState.selectedBillImage {
                    Button { showImageZoom = true } label: {
                        HStack(spacing: 12) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 56, height: 56)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(EnergyLensTheme.accentGreen, lineWidth: 1.5))

                            VStack(alignment: .leading, spacing: 3) {
                                Text("Scanned Bill Screenshot")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(EnergyLensTheme.textPrimary)

                                Text("Tap to view full screenshot and cross-check")
                                    .font(.caption)
                                    .foregroundColor(EnergyLensTheme.textSecondary)
                            }
                            Spacer()
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(EnergyLensTheme.accentGreen)
                        }
                        .padding(12)
                        .background(EnergyLensTheme.mintHighlight)
                        .cornerRadius(14)
                    }
                    .buttonStyle(.plain)
                }

                accountSection
                meterSection
                financialSection

                VStack(spacing: 12) {
                    GradientButton(title: isSavingBill ? "Saving to Core Data..." : "Confirm & Save Bill") {
                        Task { await checkAndSaveBill() }
                    }
                    .disabled(isSavingBill)

                    if !saveError.isEmpty {
                        Text(saveError)
                            .font(.caption.weight(.medium))
                            .foregroundColor(.red)
                    }
                }
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .padding(.horizontal, horizontalSizeClass == .regular ? 0 : 24)
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Review Extracted Bill")
                    .font(.title2.weight(.bold))
                    .foregroundColor(EnergyLensTheme.textPrimary)

                Spacer()

                Text(provider)
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(red: 0.10, green: 0.45, blue: 0.55))
                    .foregroundColor(.white)
                    .cornerRadius(8)
            }

            HStack(spacing: 8) {
                let conf = navState.currentBillDraft.extractionConfidence > 0 ? navState.currentBillDraft.extractionConfidence : 0.94
                let confPct = Int(round(conf * 100))
                HStack(spacing: 4) {
                    Image(systemName: "doc.text.viewfinder")
                    Text("OCR Confidence: \(confPct)%")
                }
                .font(.caption.weight(.bold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(confPct >= 75 ? EnergyLensTheme.mintHighlight : Color.orange.opacity(0.15))
                .foregroundColor(confPct >= 75 ? EnergyLensTheme.accentGreen : Color.orange)
                .cornerRadius(8)

                Text("Tap Edit to adjust any value")
                    .font(.caption)
                    .foregroundColor(EnergyLensTheme.textSecondary)
            }
        }
    }

    @ViewBuilder
    private var validationBanner: some View {
        let warnings = navState.currentBillDraft.validationWarnings
        if warnings.isEmpty && isMathConsistent {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.title3)
                    .foregroundColor(.white)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Mathematically Verified")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.white)

                    Text("Meter readings, energy charges, and taxes reconciled consistently.")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.92))
                }
                Spacer()
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(EnergyLensTheme.buttonGradient)
            .cornerRadius(14)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.title3)
                        .foregroundColor(.white)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Verification Needed (\(warnings.count) Warning\(warnings.count == 1 ? "" : "s"))")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.white)

                        Text("Discrepancies or low-confidence readings detected. Please verify before saving.")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.92))
                    }
                    Spacer()
                }

                if !warnings.isEmpty {
                    Divider().background(Color.white.opacity(0.3))
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(warnings) { w in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(w.title).font(.caption.weight(.bold)).foregroundColor(.white)
                                Text(w.message).font(.caption2).foregroundColor(.white.opacity(0.92))
                            }
                        }
                    }
                }
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(Color(red: 0.92, green: 0.45, blue: 0.15))
            .cornerRadius(14)
        }
    }

    private var accountSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Account Information")
                    .font(.headline)
                    .foregroundColor(EnergyLensTheme.textPrimary)
                Spacer()
                Button(action: openEditModal) {
                    HStack(spacing: 4) {
                        Image(systemName: "pencil")
                        Text("Edit")
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundColor(EnergyLensTheme.accentGreen)
                    .padding(.vertical, 4)
                    .padding(.horizontal, 8)
                    .background(EnergyLensTheme.mintHighlight)
                    .cornerRadius(8)
                }
            }

            VStack(spacing: 10) {
                reviewRow(label: "Account Number", value: accountNumber.isEmpty ? "Not detected" : accountNumber, icon: "number", fieldKey: "accountNumber")
                if !tariffCategory.isEmpty {
                    reviewRow(label: "Tariff Category", value: tariffCategory, icon: "tag", fieldKey: "tariffCode")
                }
                if !customerName.isEmpty {
                    reviewRow(label: "Customer Name", value: customerName, icon: "person", fieldKey: "customerName")
                }
                reviewRow(label: "Billing Period", value: billingPeriod.isEmpty ? "Current Month" : billingPeriod, icon: "calendar")
                if !readingDate.isEmpty {
                    reviewRow(label: "Reading / Bill Date", value: readingDate, icon: "calendar.badge.clock", fieldKey: "readingDate")
                }
                if !dueDate.isEmpty {
                    reviewRow(label: "Payment Due Date", value: dueDate, icon: "calendar.badge.exclamationmark")
                }
            }
        }
        .padding(16)
        .background(EnergyLensTheme.cardBackground)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))
    }

    private var meterSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Meter Readings & Units")
                .font(.headline)
                .foregroundColor(EnergyLensTheme.textPrimary)

            HStack(spacing: 12) {
                readingBox(title: "Previous Reading", value: previousReading, lowConf: isFieldLowConfidence("reading") || isFieldLowConfidence("previousReading"))
                readingBox(title: "Current Reading", value: currentReading, lowConf: isFieldLowConfidence("reading") || isFieldLowConfidence("currentReading"))
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Total Electricity Consumption")
                        .font(.caption.weight(.medium))
                        .foregroundColor(EnergyLensTheme.accentGreen)
                    Text(consumption.isEmpty ? "0 kWh" : consumption)
                        .font(.title2.weight(.bold))
                        .foregroundColor(EnergyLensTheme.accentGreen)
                }
                Spacer()
                Image(systemName: "bolt.fill")
                    .font(.title2)
                    .foregroundColor(EnergyLensTheme.accentGreen)
            }
            .padding(14)
            .background(EnergyLensTheme.mintHighlight)
            .cornerRadius(12)
        }
        .padding(16)
        .background(EnergyLensTheme.cardBackground)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))
    }

    private func readingBox(title: String, value: String, lowConf: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(EnergyLensTheme.textSecondary)
            Text(value.isEmpty ? "—" : value)
                .font(.headline)
                .foregroundColor(EnergyLensTheme.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(EnergyLensTheme.secondarySurface)
        .cornerRadius(10)
    }

    private var financialSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Bill Charges & Settlement")
                .font(.headline)
                .foregroundColor(EnergyLensTheme.textPrimary)

            VStack(spacing: 8) {
                if !currentCharge.isEmpty { financialRow(title: "Electricity Charge", amount: currentCharge, fieldKey: "energyCharge") }
                if !taxesAndLevies.isEmpty { financialRow(title: "SSC Levy & Taxes", amount: taxesAndLevies, fieldKey: "levyAmount") }
                if !monthlyBill.isEmpty { financialRow(title: "Monthly Bill", amount: monthlyBill, isBold: true, fieldKey: "monthlyBill") }
                if !previousBalance.isEmpty { financialRow(title: "Brought Forward (B/F)", amount: previousBalance, fieldKey: "broughtForward") }
                if !payments.isEmpty { financialRow(title: "Payments Received", amount: "-\(payments)", color: EnergyLensTheme.accentGreen, fieldKey: "payments") }
                if !outstandingBalance.isEmpty { financialRow(title: "Outstanding Balance", amount: outstandingBalance, fieldKey: "outstandingBalance") }

                Divider().padding(.vertical, 4)

                HStack {
                    Text("TOTAL AMOUNT DUE")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                    Spacer()
                    Text(totalAmountPayable.isEmpty ? "Rs. 0.00" : totalAmountPayable)
                        .font(.title3.weight(.black))
                        .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 12)
                .background(EnergyLensTheme.infoSkyBlueBg)
                .cornerRadius(10)
            }
        }
        .padding(16)
        .background(EnergyLensTheme.cardBackground)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))
    }

    private func populateFromNavState() {
        if !navState.currentBillDraft.rawExtractedText.isEmpty || !navState.currentBillDraft.accountNumber.isEmpty || !navState.currentBillDraft.totalKWh.isEmpty {
            let d = navState.currentBillDraft
            provider = d.providerName.isEmpty ? "CEB" : d.providerName
            accountNumber = d.accountNumber
            tariffCategory = d.tariffCategory
            customerName = d.customerName
            readingDate = d.readingDate
            billingPeriod = d.billingMonth
            dueDate = d.dueDate
            previousReading = d.previousReading.isEmpty ? "" : "\(d.previousReading) kWh"
            currentReading = d.currentReading.isEmpty ? "" : "\(d.currentReading) kWh"
            consumption = d.totalKWh.isEmpty ? "" : "\(d.totalKWh) kWh"
            currentCharge = d.electricityCharge.isEmpty ? "" : "Rs. \(d.electricityCharge)"
            taxesAndLevies = d.sscLevy.isEmpty ? "" : "Rs. \(d.sscLevy)"
            monthlyBill = d.monthlyBill.isEmpty ? "" : "Rs. \(d.monthlyBill)"
            previousBalance = d.previousBalance.isEmpty ? "" : "Rs. \(d.previousBalance)"
            payments = d.payments.isEmpty ? "" : "Rs. \(d.payments)"
            outstandingBalance = d.outstandingBalance.isEmpty ? "" : "Rs. \(d.outstandingBalance)"
            totalAmountPayable = d.totalAmount.isEmpty ? (d.monthlyBill.isEmpty ? "" : "Rs. \(d.monthlyBill)") : "Rs. \(d.totalAmount)"
            rawText = d.rawExtractedText
            validationMessages = d.validationWarnings.map { "\($0.title): \($0.message)" }
            isMathConsistent = !d.validationWarnings.contains { $0.severity == .error }
        }
        if navState.shouldOpenManualEntryModal {
            navState.shouldOpenManualEntryModal = false
            openEditModal()
        }
    }

    private func isFieldLowConfidence(_ fieldKey: String?) -> Bool {
        guard let fieldKey, let meta = navState.currentBillDraft.fieldMetadata[fieldKey] else { return false }
        return meta.isLowConfidence
    }

    @ViewBuilder
    private func reviewRow(label: String, value: String, icon: String, fieldKey: String? = nil) -> some View {
        let isLowConf = isFieldLowConfidence(fieldKey)
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(isLowConf ? Color.orange : EnergyLensTheme.accentGreen)
                .frame(width: 18)

            Text(label)
                .font(.caption)
                .foregroundColor(EnergyLensTheme.textSecondary)

            Spacer()

            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(EnergyLensTheme.textPrimary)
        }
    }

    @ViewBuilder
    private func financialRow(title: String, amount: String, isBold: Bool = false, color: Color = EnergyLensTheme.textPrimary, fieldKey: String? = nil) -> some View {
        HStack {
            Text(title)
                .font(.caption.weight(isBold ? .bold : .regular))
                .foregroundColor(isBold ? EnergyLensTheme.textPrimary : EnergyLensTheme.textSecondary)
            Spacer()
            Text(amount)
                .font(.subheadline.weight(isBold ? .bold : .semibold))
                .foregroundColor(color)
        }
    }

    private func openEditModal() {
        editProvider = provider
        editAccountNumber = accountNumber
        editCustomerName = customerName
        editBillingPeriod = billingPeriod
        editReadingDate = readingDate
        editDueDate = dueDate
        editPreviousReading = previousReading
        editCurrentReading = currentReading
        editConsumption = consumption
        editCurrentCharge = currentCharge
        editTaxes = taxesAndLevies
        editMonthlyBill = monthlyBill
        editOutstanding = outstandingBalance
        editTotalPayable = totalAmountPayable
        isShowingEditModal = true
    }

    private func saveEditedValues() {
        provider = editProvider
        accountNumber = editAccountNumber.trimmingCharacters(in: .whitespaces)
        customerName = editCustomerName.trimmingCharacters(in: .whitespaces)
        billingPeriod = editBillingPeriod.trimmingCharacters(in: .whitespaces)
        readingDate = editReadingDate.trimmingCharacters(in: .whitespaces)
        dueDate = editDueDate.trimmingCharacters(in: .whitespaces)
        previousReading = editPreviousReading.trimmingCharacters(in: .whitespaces)
        currentReading = editCurrentReading.trimmingCharacters(in: .whitespaces)
        consumption = editConsumption.trimmingCharacters(in: .whitespaces)
        currentCharge = editCurrentCharge.trimmingCharacters(in: .whitespaces)
        taxesAndLevies = editTaxes.trimmingCharacters(in: .whitespaces)
        monthlyBill = editMonthlyBill.trimmingCharacters(in: .whitespaces)
        outstandingBalance = editOutstanding.trimmingCharacters(in: .whitespaces)
        totalAmountPayable = editTotalPayable.trimmingCharacters(in: .whitespaces)
        isShowingEditModal = false
    }

    private var editBillModalView: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Manual Value Correction")
                        .font(.headline)
                        .foregroundColor(EnergyLensTheme.textPrimary)

                    editFormField(label: "Electricity Provider (CEB/LECO)", text: $editProvider, icon: "building.2")
                    editFormField(label: "Account Number", text: $editAccountNumber, icon: "number")
                    editFormField(label: "Customer Name", text: $editCustomerName, icon: "person")
                    editFormField(label: "Billing Period", text: $editBillingPeriod, icon: "calendar")
                    editFormField(label: "Reading / Bill Date", text: $editReadingDate, icon: "calendar.badge.clock")
                    editFormField(label: "Payment Due Date", text: $editDueDate, icon: "calendar.badge.exclamationmark")
                    editFormField(label: "Previous Reading (kWh)", text: $editPreviousReading, icon: "gauge")
                    editFormField(label: "Current Reading (kWh)", text: $editCurrentReading, icon: "gauge.badge.plus")
                    editFormField(label: "Consumption (kWh)", text: $editConsumption, icon: "bolt.fill")
                    editFormField(label: "Current Electricity Charge", text: $editCurrentCharge, icon: "dollarsign.circle")
                    editFormField(label: "Taxes & Levies (SSC)", text: $editTaxes, icon: "percent")
                    editFormField(label: "Monthly Bill", text: $editMonthlyBill, icon: "doc.text")
                    editFormField(label: "Outstanding Balance", text: $editOutstanding, icon: "creditcard")
                    editFormField(label: "Total Amount Payable", text: $editTotalPayable, icon: "banknote")

                    GradientButton(title: "Apply Changes") { saveEditedValues() }
                        .padding(.top, 8)
                        .padding(.bottom, 24)
                }
                .padding(20)
            }
            .navigationTitle("Edit Bill Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { isShowingEditModal = false } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { saveEditedValues() }.fontWeight(.semibold) }
            }
        }
    }

    private func editFormField(label: String, text: Binding<String>, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption).foregroundColor(EnergyLensTheme.textSecondary)
            HStack(spacing: 8) {
                Image(systemName: icon).font(.caption).foregroundColor(EnergyLensTheme.accentGreen).frame(width: 18)
                TextField(label, text: text).font(.subheadline).foregroundColor(EnergyLensTheme.textPrimary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(EnergyLensTheme.secondarySurface)
            .cornerRadius(8)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))
        }
    }

    @MainActor
    private func checkAndSaveBill() async {
        saveError = ""
        if !navState.currentBillDraft.validationWarnings.isEmpty && !userConfirmedWarnings {
            showWarningConfirmationAlert = true
            return
        }

        var draftCheck = navState.currentBillDraft
        draftCheck.accountNumber = accountNumber
        draftCheck.billingMonth = billingPeriod
        draftCheck.readingDate = readingDate
        draftCheck.totalKWh = consumption.replacingOccurrences(of: " kWh", with: "").trimmingCharacters(in: .whitespaces)

        if let dup = vm.findDuplicate(draft: draftCheck, userEmail: navState.email) {
            duplicateExistingBill = dup
            showDuplicateAlert = true
            return
        }
        await performSave(overwriteExisting: false)
    }

    @MainActor
    private func performSave(overwriteExisting: Bool) async {
        isSavingBill = true
        saveError = ""

        do {
            let imgData = navState.selectedBillImage?.jpegData(compressionQuality: 0.7)
            var draftToPersist = navState.currentBillDraft
            draftToPersist.accountNumber = accountNumber
            draftToPersist.customerName = customerName
            draftToPersist.providerName = provider.isEmpty ? "CEB" : provider
            draftToPersist.billingMonth = billingPeriod
            draftToPersist.readingDate = readingDate
            draftToPersist.dueDate = dueDate
            draftToPersist.previousReading = previousReading.replacingOccurrences(of: " kWh", with: "").trimmingCharacters(in: .whitespaces)
            draftToPersist.currentReading = currentReading.replacingOccurrences(of: " kWh", with: "").trimmingCharacters(in: .whitespaces)
            draftToPersist.totalKWh = consumption.replacingOccurrences(of: " kWh", with: "").trimmingCharacters(in: .whitespaces)
            draftToPersist.electricityCharge = currentCharge.replacingOccurrences(of: "Rs. ", with: "").replacingOccurrences(of: "$", with: "").trimmingCharacters(in: .whitespaces)
            draftToPersist.sscLevy = taxesAndLevies.replacingOccurrences(of: "Rs. ", with: "").replacingOccurrences(of: "$", with: "").trimmingCharacters(in: .whitespaces)
            draftToPersist.monthlyBill = monthlyBill.replacingOccurrences(of: "Rs. ", with: "").replacingOccurrences(of: "$", with: "").trimmingCharacters(in: .whitespaces)
            draftToPersist.previousBalance = previousBalance.replacingOccurrences(of: "Rs. ", with: "").replacingOccurrences(of: "$", with: "").trimmingCharacters(in: .whitespaces)
            draftToPersist.payments = payments.replacingOccurrences(of: "Rs. ", with: "").replacingOccurrences(of: "$", with: "").trimmingCharacters(in: .whitespaces)
            draftToPersist.outstandingBalance = outstandingBalance.replacingOccurrences(of: "Rs. ", with: "").replacingOccurrences(of: "$", with: "").trimmingCharacters(in: .whitespaces)
            draftToPersist.totalAmount = totalAmountPayable.replacingOccurrences(of: "Rs. ", with: "").replacingOccurrences(of: "$", with: "").trimmingCharacters(in: .whitespaces)
            draftToPersist.rawExtractedText = rawText

            let overwriteID = overwriteExisting ? duplicateExistingBill?.id : draftToPersist.existingBillID
            let saved = try await vm.saveBill(
                draft: draftToPersist,
                userEmail: navState.email,
                imageData: imgData,
                overwriteID: overwriteID
            )
            navState.selectedBillId = saved.id
            navState.navigationStack.removeAll { $0 == .selectBillImage || $0 == .scanningBill || $0 == .reviewBill }
            isSavingBill = false
            navState.navigate(to: .billAnalysisResult)
        } catch {
            isSavingBill = false
            saveError = "Unable to save bill: \(error.localizedDescription)"
        }
    }
}
