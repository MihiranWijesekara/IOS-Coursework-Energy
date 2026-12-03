//
//  BillDetailView.swift
//  ios-final-coursework
//
//  Comprehensive Bill Inspection, Adaptive iPad Split Inspector,
//  Permanent Core Data Editing, ShareLink, and Deletion.
//

import SwiftUI

public struct BillDetailView: View {
    @EnvironmentObject var navState: AppNavigationState
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    public let billId: UUID?

    @State private var activeBill: BillRecord?
    @State private var showDeleteConfirm = false
    @State private var showEditModal = false
    @State private var showImageZoom = false

    @State private var editAccountNo = ""
    @State private var editCustomerName = ""
    @State private var editPrevReading = ""
    @State private var editCurrReading = ""
    @State private var editConsumption = ""
    @State private var editCurrentCharge = ""
    @State private var editTaxes = ""
    @State private var editOutstanding = ""
    @State private var editTotalPayable = ""
    @State private var editPeriodText = ""

    public init(billId: UUID? = nil) {
        self.billId = billId
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                CustomBackButton(title: "Bill History") {
                    navState.navigate(to: .billHistory)
                }
                Spacer()
                if let b = activeBill {
                    HStack(spacing: 8) {
                        ShareLink(item: shareSummary(for: b)) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(EnergyLensTheme.accentGreen)
                                .padding(8)
                                .background(EnergyLensTheme.mintHighlight)
                                .cornerRadius(8)
                        }
                        .accessibilityLabel("Share bill summary")

                        Button(action: openEditModal) {
                            HStack(spacing: 4) {
                                Image(systemName: "pencil")
                                Text("Edit")
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(EnergyLensTheme.accentGreen)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(EnergyLensTheme.mintHighlight)
                            .cornerRadius(8)
                        }

                        Button(role: .destructive) {
                            showDeleteConfirm = true
                        } label: {
                            Label("Delete", systemImage: "trash")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.red)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.red.opacity(0.08))
                                .cornerRadius(8)
                        }
                    }
                }
            }
            .padding(.top, 12)
            .padding(.bottom, 16)
            .padding(.horizontal, 24)

            if let b = activeBill {
                if horizontalSizeClass == .regular, let data = b.imageData, let img = UIImage(data: data) {
                    HStack(alignment: .top, spacing: 20) {
                        ScrollView([.horizontal, .vertical]) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFit()
                                .cornerRadius(16)
                        }
                        .frame(maxWidth: 400)
                        .background(EnergyLensTheme.cardBackground)
                        .cornerRadius(16)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))

                        detailScrollView(for: b)
                    }
                    .padding(.horizontal, 24)
                } else {
                    detailScrollView(for: b)
                }
            } else {
                VStack(spacing: 16) {
                    Spacer()
                    Image(systemName: "doc.questionmark")
                        .font(.largeTitle)
                        .foregroundColor(EnergyLensTheme.textSecondary)
                    Text("Bill record not found")
                        .font(.headline)
                        .foregroundColor(EnergyLensTheme.textPrimary)
                    GradientButton(title: "Go to Bill History") {
                        navState.navigate(to: .billHistory)
                    }
                    Spacer()
                }
                .padding(24)
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .onAppear { loadBill() }
        .sheet(isPresented: $showEditModal) { editBillModal }
        .sheet(isPresented: $showImageZoom) {
            if let data = activeBill?.imageData, let img = UIImage(data: data) {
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
        .alert("Delete Electricity Bill?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) { performDelete() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently remove the bill record from Core Data.")
        }
    }

    private func detailScrollView(for b: BillRecord) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                // Hero Card
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(b.providerName)
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.white.opacity(0.2))
                            .foregroundColor(.white)
                            .cornerRadius(6)

                        Spacer()

                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                            Text(b.isVerified ? "Verified Bill" : "Imported")
                        }
                        .font(.caption.weight(.medium))
                        .foregroundColor(Color(red: 0.72, green: 0.95, blue: 0.82))
                    }

                    Text(b.billingMonth.isEmpty ? BillRecord.formatPeriod(start: b.periodStart, end: b.periodEnd) : b.billingMonth)
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))

                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(String(format: "%.0f", b.totalKWh))
                            .font(.system(size: 46, weight: .bold))
                            .foregroundColor(.white)

                        Text("kWh")
                            .font(.title3)
                            .foregroundColor(.white)

                        Spacer()

                        VStack(alignment: .trailing, spacing: 2) {
                            Text("TOTAL DUE")
                                .font(.caption2.weight(.bold))
                                .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                            Text("\(b.currencySymbol) \(String(format: "%.2f", b.totalAmount))")
                                .font(.title3.weight(.black))
                                .foregroundColor(.white)
                        }
                    }
                }
                .padding(20)
                .background(EnergyLensTheme.cardGradient)
                .cornerRadius(20)
                .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)

                if horizontalSizeClass != .regular, let data = b.imageData, let img = UIImage(data: data) {
                    Button { showImageZoom = true } label: {
                        HStack(spacing: 12) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 54, height: 54)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Original Bill Screenshot").font(.subheadline.weight(.bold)).foregroundColor(EnergyLensTheme.textPrimary)
                                Text("Stored locally in Core Data · Tap to inspect").font(.caption).foregroundColor(EnergyLensTheme.textSecondary)
                            }
                            Spacer()
                            Image(systemName: "arrow.up.left.and.arrow.down.right").foregroundColor(EnergyLensTheme.accentGreen)
                        }
                        .padding(12)
                        .background(EnergyLensTheme.mintHighlight)
                        .cornerRadius(14)
                    }
                    .buttonStyle(.plain)
                }

                // Account & Customer Card
                VStack(alignment: .leading, spacing: 10) {
                    Text("Customer & Account Details").font(.headline).foregroundColor(EnergyLensTheme.textPrimary)
                    detailItem(label: "Account Number", value: b.accountNumber.isEmpty ? "—" : b.accountNumber, icon: "number")
                    if !b.customerName.isEmpty { detailItem(label: "Customer Name", value: b.customerName, icon: "person") }
                    if !b.tariffCategory.isEmpty { detailItem(label: "Tariff Category", value: b.tariffCategory, icon: "tag") }
                    if !b.readingDate.isEmpty { detailItem(label: "Reading Date", value: b.readingDate, icon: "calendar.badge.clock") }
                    if !b.dueDate.isEmpty { detailItem(label: "Payment Due Date", value: b.dueDate, icon: "calendar.badge.exclamationmark") }
                    detailItem(label: "Uploaded On", value: b.scannedDate.formatted(date: .medium, time: .omitted), icon: "arrow.up.doc")
                }
                .padding(16)
                .background(EnergyLensTheme.cardBackground)
                .cornerRadius(16)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))

                // Meter Readings Card
                VStack(alignment: .leading, spacing: 12) {
                    Text("Meter Readings & Units").font(.headline).foregroundColor(EnergyLensTheme.textPrimary)
                    HStack(spacing: 12) {
                        readingTile(title: "Previous Reading", value: b.previousReading.map { "\($0) kWh" } ?? "—")
                        readingTile(title: "Current Reading", value: b.currentReading.map { "\($0) kWh" } ?? "—")
                    }
                    if let p = b.previousReading, let c = b.currentReading, c >= p {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill").foregroundColor(EnergyLensTheme.accentGreen)
                            Text("Difference: \(c) - \(p) = \(c - p) Units")
                                .font(.caption.weight(.medium))
                                .foregroundColor(EnergyLensTheme.accentGreen)
                        }
                    }
                }
                .padding(16)
                .background(EnergyLensTheme.cardBackground)
                .cornerRadius(16)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))

                // Financial Breakdown Card
                VStack(alignment: .leading, spacing: 10) {
                    Text("Charges Breakdown").font(.headline).foregroundColor(EnergyLensTheme.textPrimary)
                    if b.hasEnergyChargeValue || b.electricityCharge > 0 {
                        financialItem(title: "Electricity Charge", amount: "\(b.currencySymbol) \(String(format: "%.2f", b.electricityCharge))")
                    }
                    if b.hasLevyValue || b.sscLevy > 0 {
                        financialItem(title: "SSC Levy & Taxes", amount: "\(b.currencySymbol) \(String(format: "%.2f", b.sscLevy))")
                    }
                    if b.hasPreviousBalanceValue || b.previousBalance != 0 {
                        financialItem(title: "Brought Forward (B/F)", amount: "\(b.currencySymbol) \(String(format: "%.2f", b.previousBalance))")
                    }
                    if b.hasPaymentsValue || b.payments != 0 {
                        financialItem(title: "Payments Received", amount: "-\(b.currencySymbol) \(String(format: "%.2f", b.payments))", color: EnergyLensTheme.accentGreen)
                    }
                    if b.hasOutstandingValue || b.outstandingBalance != 0 {
                        financialItem(title: "Outstanding Balance", amount: "\(b.currencySymbol) \(String(format: "%.2f", b.outstandingBalance))")
                    }

                    Divider().padding(.vertical, 4)

                    HStack {
                        Text("Total Amount Payable")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                        Spacer()
                        Text("\(b.currencySymbol) \(String(format: "%.2f", b.totalAmount))")
                            .font(.title3.weight(.black))
                            .foregroundColor(EnergyLensTheme.infoSkyBlueText)
                    }
                }
                .padding(16)
                .background(EnergyLensTheme.cardBackground)
                .cornerRadius(16)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))

                VStack(spacing: 12) {
                    GradientButton(title: "Edit Bill Information") { openEditModal() }

                    Button { showDeleteConfirm = true } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "trash")
                            Text("Delete This Bill")
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.red)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.red.opacity(0.08))
                        .cornerRadius(12)
                    }
                }
                .padding(.top, 4)
                .padding(.bottom, 28)
            }
            .padding(.horizontal, horizontalSizeClass == .regular ? 0 : 24)
        }
    }

    private func readingTile(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundColor(EnergyLensTheme.textSecondary)
            Text(value).font(.headline).foregroundColor(EnergyLensTheme.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(EnergyLensTheme.secondarySurface)
        .cornerRadius(10)
    }

    @ViewBuilder
    private func detailItem(label: String, value: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).font(.caption).foregroundColor(EnergyLensTheme.accentGreen).frame(width: 18)
            Text(label).font(.caption).foregroundColor(EnergyLensTheme.textSecondary)
            Spacer()
            Text(value).font(.subheadline.weight(.semibold)).foregroundColor(EnergyLensTheme.textPrimary)
        }
    }

    @ViewBuilder
    private func financialItem(title: String, amount: String, color: Color = EnergyLensTheme.textPrimary) -> some View {
        HStack {
            Text(title).font(.caption).foregroundColor(EnergyLensTheme.textSecondary)
            Spacer()
            Text(amount).font(.subheadline.weight(.semibold)).foregroundColor(color)
        }
    }

    private func loadBill() {
        let bills = CoreDataPersistenceRepository.shared.fetchBills(for: navState.email)
        if let id = billId {
            activeBill = bills.first { $0.id == id } ?? bills.first
        } else {
            activeBill = bills.first
        }
    }

    private func openEditModal() {
        guard let b = activeBill else { return }
        editAccountNo = b.accountNumber
        editCustomerName = b.customerName
        editPrevReading = b.previousReading.map(String.init) ?? ""
        editCurrReading = b.currentReading.map(String.init) ?? ""
        editConsumption = String(format: "%.0f", b.totalKWh)
        editCurrentCharge = String(format: "%.2f", b.electricityCharge)
        editTaxes = String(format: "%.2f", b.sscLevy)
        editOutstanding = String(format: "%.2f", b.outstandingBalance)
        editTotalPayable = String(format: "%.2f", b.totalAmount)
        editPeriodText = b.billingMonth
        showEditModal = true
    }

    private func savePermanentEdits() {
        guard var b = activeBill else { return }
        b.accountNumber = editAccountNo
        b.customerName = editCustomerName
        b.previousReading = Int(editPrevReading)
        b.currentReading = Int(editCurrReading)
        b.totalKWh = Double(editConsumption) ?? b.totalKWh
        b.electricityCharge = Double(editCurrentCharge) ?? b.electricityCharge
        b.sscLevy = Double(editTaxes) ?? b.sscLevy
        b.outstandingBalance = Double(editOutstanding) ?? b.outstandingBalance
        b.totalAmount = Double(editTotalPayable) ?? b.totalAmount
        b.billingMonth = editPeriodText

        try? CoreDataPersistenceRepository.shared.updateBill(b)
        activeBill = b
        syncWidget()
        Task { try? await FirebaseRESTService.shared.syncBill(bill: b) }
        showEditModal = false
    }

    private func performDelete() {
        guard let b = activeBill else { navState.navigateBack(); return }
        try? CoreDataPersistenceRepository.shared.deleteBill(id: b.id, userEmail: navState.email)
        syncWidget()
        navState.navigateBack()
    }

    private func syncWidget() {
        let bills = CoreDataPersistenceRepository.shared.fetchBills(for: navState.email)
        let apps = CoreDataPersistenceRepository.shared.fetchAppliances(for: navState.email)
        let user = CoreDataPersistenceRepository.shared.findUser(email: navState.email)
        WidgetDataStore.shared.syncFrom(bills: bills, appliances: apps, user: user)
    }

    private func shareSummary(for b: BillRecord) -> String {
        """
        EnergyLens Electricity Bill Summary
        Provider: \(b.providerName)
        Period: \(b.billingMonth)
        Account: \(b.accountNumber)
        Consumption: \(Int(round(b.totalKWh))) kWh
        Total Due: \(b.currencySymbol) \(String(format: "%.2f", b.totalAmount))
        """
    }

    private var editBillModal: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    formField(label: "Account Number", text: $editAccountNo, icon: "number")
                    formField(label: "Customer Name", text: $editCustomerName, icon: "person")
                    formField(label: "Billing Period", text: $editPeriodText, icon: "calendar")
                    formField(label: "Previous Reading (kWh)", text: $editPrevReading, icon: "gauge")
                    formField(label: "Current Reading (kWh)", text: $editCurrReading, icon: "gauge.badge.plus")
                    formField(label: "Consumption (kWh)", text: $editConsumption, icon: "bolt.fill")
                    formField(label: "Current Electricity Charge", text: $editCurrentCharge, icon: "dollarsign.circle")
                    formField(label: "Taxes / Levies (SSC)", text: $editTaxes, icon: "percent")
                    formField(label: "Outstanding Balance", text: $editOutstanding, icon: "creditcard")
                    formField(label: "Total Amount Payable", text: $editTotalPayable, icon: "banknote")

                    GradientButton(title: "Save Changes Permanently") { savePermanentEdits() }
                        .padding(.top, 10)
                        .padding(.bottom, 24)
                }
                .padding(20)
            }
            .navigationTitle("Edit Bill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showEditModal = false } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { savePermanentEdits() }.fontWeight(.semibold) }
            }
        }
    }

    private func formField(label: String, text: Binding<String>, icon: String) -> some View {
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
}
