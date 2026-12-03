//
//  ProfileView.swift
//  ios-final-coursework
//

import SwiftUI

public struct ProfileView: View {
    @EnvironmentObject var navState: AppNavigationState

    @AppStorage("hasRegisteredAccount") private var hasRegisteredAccount: Bool = false
    @AppStorage("lastLoggedInEmail") private var lastLoggedInEmail: String = ""

    @State private var showEditProfileSheet = false
    @State private var showChangePasscodeSheet = false
    @State private var showResetAlert = false
    @State private var showAboutSheet = false
    @State private var showUnitsSheet = false
    @State private var cloudSyncStatusMessage = ""
    @State private var showCloudSyncAlert = false

    @State private var editFirstName = ""
    @State private var editLastName = ""
    @State private var editPhone = ""
    @State private var editTown = ""
    @State private var editOccupants = 3

    @State private var newPasscode = ""
    @State private var confirmPasscode = ""
    @State private var passcodeAlertMessage = ""
    @State private var showPasscodeAlert = false

    @State private var widgetSnapshot: EnergyWidgetSnapshot = WidgetDataStore.shared.loadSnapshot()

    public init() {}

    private var currentUser: UserRecord? {
        CoreDataPersistenceRepository.shared.findUser(email: navState.email)
    }

    public var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    Text("ENERGYLENS")
                        .font(.caption.weight(.bold))
                        .foregroundColor(EnergyLensTheme.textSecondary)
                        .tracking(0.8)
                        .padding(.top, 12)

                    Text("Profile")
                        .font(.largeTitle.weight(.bold))
                        .foregroundColor(EnergyLensTheme.textPrimary)

                    // User Header Gradient Card
                    HStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(EnergyLensTheme.logoSkyBlue)
                                .frame(width: 52, height: 52)

                            Text(navState.initials)
                                .font(.headline.weight(.bold))
                                .foregroundColor(Color(red: 0.08, green: 0.22, blue: 0.35))
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(navState.firstName) \(navState.lastName)")
                                .font(.title3.weight(.bold))
                                .foregroundColor(.white)

                            Text(navState.email)
                                .font(.subheadline)
                                .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                        }

                        Spacer()

                        Button {
                            prepareEditProfile()
                            showEditProfileSheet = true
                        } label: {
                            Image(systemName: "pencil.circle.fill")
                                .font(.title2)
                                .foregroundColor(.white.opacity(0.9))
                        }
                        .accessibilityLabel("Edit profile")
                    }
                    .padding(20)
                    .background(EnergyLensTheme.cardGradient)
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)

                    // Settings & Options Menu (All rows wired)
                    VStack(spacing: 0) {
                        menuRow(icon: "person", iconBg: Color(red: 0.25, green: 0.60, blue: 0.85), title: "Edit Profile & Location", subtitle: "Update name, phone & town", rightValue: nil, showDivider: true) {
                            prepareEditProfile()
                            showEditProfileSheet = true
                        }

                        menuRow(icon: "location.circle", iconBg: Color(red: 0.50, green: 0.40, blue: 0.80), title: "Location & Weather", subtitle: navState.town.isEmpty ? "Colombo" : navState.town, rightValue: nil, showDivider: true) {
                            navState.navigate(to: .weatherDetails)
                        }

                        menuRow(icon: "bell", iconBg: Color(red: 0.40, green: 0.50, blue: 0.85), title: "Notifications", subtitle: nil, rightValue: nil, showDivider: true) {
                            navState.navigate(to: .notifications)
                        }

                        menuRow(icon: "faceid", iconBg: Color(red: 0.15, green: 0.60, blue: 0.40), title: "Face ID & Security", subtitle: "Change fallback passcode (Keychain)", rightValue: nil, showDivider: true) {
                            newPasscode = ""
                            confirmPasscode = ""
                            showChangePasscodeSheet = true
                        }

                        menuRow(icon: "powerplug", iconBg: Color(red: 0.15, green: 0.60, blue: 0.65), title: "Appliance Preferences", subtitle: nil, rightValue: nil, showDivider: true) {
                            navState.navigate(to: .appliances)
                        }

                        menuRow(icon: "icloud.fill", iconBg: Color(red: 0.20, green: 0.55, blue: 0.90), title: "Firebase Cloud Sync", subtitle: "energylens-coursework · Tap to sync", rightValue: "Active", showDivider: true) {
                            Task { await performCloudSync() }
                        }

                        menuRow(icon: "ruler", iconBg: Color(red: 0.85, green: 0.65, blue: 0.20), title: "Units & Currency", subtitle: nil, rightValue: "kWh / LKR", showDivider: true) {
                            showUnitsSheet = true
                        }

                        menuRow(icon: "info.circle", iconBg: Color(red: 0.45, green: 0.40, blue: 0.80), title: "About EnergyLens", subtitle: "NIBM BSCCOMP25.1P · v1.0", rightValue: nil, showDivider: false) {
                            showAboutSheet = true
                        }
                    }
                    .background(EnergyLensTheme.cardBackground)
                    .cornerRadius(18)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(EnergyLensTheme.borderSubtle, lineWidth: 1)
                    )

                    // Home Screen Widget (WidgetKit) live preview
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Home Screen Widget (WidgetKit)")
                            .font(.headline.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textPrimary)

                        Text("Live preview of the EnergyLens widget. Long-press your Home Screen and add \"EnergyLens Summary\".")
                            .font(.caption)
                            .foregroundColor(EnergyLensTheme.textSecondary)

                        EnergyLensWidgetEntryView(entry: EnergyWidgetEntry(date: Date(), snapshot: widgetSnapshot))
                            .frame(maxWidth: .infinity)
                            .frame(height: 160)
                            .background(EnergyLensTheme.cardGradient)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .shadow(color: Color.black.opacity(0.12), radius: 8, x: 0, y: 4)
                    }
                    .onAppear {
                        widgetSnapshot = WidgetDataStore.shared.loadSnapshot()
                    }

                    // Account Actions
                    VStack(spacing: 12) {
                        Button {
                            navState.navigate(to: .secureData)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "lock.shield.fill")
                                Text("Lock App (Test Biometrics)")
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(EnergyLensTheme.textPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(EnergyLensTheme.cardBackground)
                            .cornerRadius(14)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(EnergyLensTheme.borderSubtle, lineWidth: 1.2)
                            )
                        }

                        Button {
                            navState.resetForSignOut()
                            navState.navigate(to: .signIn)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                Text("Sign Out")
                            }
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color(red: 0.88, green: 0.24, blue: 0.24))
                            .cornerRadius(14)
                            .shadow(color: Color.red.opacity(0.2), radius: 6, x: 0, y: 3)
                        }

                        Button {
                            showResetAlert = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "trash")
                                Text("Reset All Data (Fresh Launch Test)")
                            }
                            .font(.caption.weight(.medium))
                            .foregroundColor(EnergyLensTheme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                        }
                    }
                    .padding(.top, 4)
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 20)
            }

            CustomTabBar(selectedTab: $navState.selectedTab) { tab in
                switch tab {
                case .home: navState.navigate(to: .home)
                case .analysis: navState.navigate(to: .analysis)
                case .savings: navState.navigate(to: .savingsSimulator)
                case .profile: navState.navigate(to: .profile)
                }
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .sheet(isPresented: $showEditProfileSheet) { editProfileSheet }
        .sheet(isPresented: $showChangePasscodeSheet) { changePasscodeSheet }
        .sheet(isPresented: $showUnitsSheet) { unitsSheet }
        .sheet(isPresented: $showAboutSheet) { aboutSheet }
        .alert("Cloud Sync", isPresented: $showCloudSyncAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(cloudSyncStatusMessage)
        }
        .alert("Reset All Data?", isPresented: $showResetAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Reset Everything", role: .destructive) { resetAllData() }
        } message: {
            Text("This will delete all saved Core Data records and Keychain credentials so you can test from the first-time splash screen.")
        }
    }

    // MARK: - Sheets

    private var editProfileSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text("Edit Profile & Location")
                    .font(.title2.weight(.bold))
                    .foregroundColor(EnergyLensTheme.textPrimary)
                    .padding(.top, 10)

                VStack(spacing: 16) {
                    sheetInputField(label: "First Name", text: $editFirstName)
                    sheetInputField(label: "Last Name", text: $editLastName)
                    sheetInputField(label: "Phone Number", text: $editPhone)
                    sheetInputField(label: "Town / City", text: $editTown)

                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Household Occupants (Family Size)")
                                .font(.caption)
                                .foregroundColor(EnergyLensTheme.textSecondary)
                            Text("\(editOccupants) \(editOccupants == 1 ? "person" : "people")")
                                .font(.body.weight(.semibold))
                                .foregroundColor(EnergyLensTheme.textPrimary)
                        }
                        Spacer()
                        Stepper("", value: $editOccupants, in: 1...12)
                            .labelsHidden()
                    }
                    .padding(.vertical, 4)
                    Divider().background(EnergyLensTheme.fieldBorder)
                }

                Spacer()

                GradientButton(title: "Save & Sync Cloud") {
                    saveProfile()
                    showEditProfileSheet = false
                }
                .padding(.bottom, 16)
            }
            .padding(.horizontal, 24)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showEditProfileSheet = false }
                }
            }
        }
    }

    private var changePasscodeSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text("Change Passcode")
                    .font(.title2.weight(.bold))
                    .foregroundColor(EnergyLensTheme.textPrimary)
                    .padding(.top, 10)

                Text("Enter a new 4 to 6 digit numeric PIN. It is hashed and stored securely in Keychain.")
                    .font(.subheadline)
                    .foregroundColor(EnergyLensTheme.textSecondary)

                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("New Passcode (4–6 digits)")
                            .font(.caption)
                            .foregroundColor(EnergyLensTheme.textSecondary)

                        SecureField("New Passcode", text: $newPasscode)
                            .keyboardType(.numberPad)
                            .font(.body)
                            .padding(.bottom, 4)
                            .onChange(of: newPasscode) { _, newValue in
                                let digits = String(newValue.filter { $0.isASCII && $0.isNumber }.prefix(6))
                                if digits != newValue { newPasscode = digits }
                            }
                        Divider().background(EnergyLensTheme.fieldBorder)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Confirm Passcode")
                            .font(.caption)
                            .foregroundColor(EnergyLensTheme.textSecondary)

                        SecureField("Confirm Passcode", text: $confirmPasscode)
                            .keyboardType(.numberPad)
                            .font(.body)
                            .padding(.bottom, 4)
                            .onChange(of: confirmPasscode) { _, newValue in
                                let digits = String(newValue.filter { $0.isASCII && $0.isNumber }.prefix(6))
                                if digits != newValue { confirmPasscode = digits }
                            }
                        Divider().background(EnergyLensTheme.fieldBorder)
                    }
                }

                Spacer()

                GradientButton(title: "Update Passcode") {
                    guard (4...6).contains(newPasscode.count) else {
                        passcodeAlertMessage = "Passcode must be between 4 and 6 digits."
                        showPasscodeAlert = true
                        return
                    }
                    guard newPasscode == confirmPasscode else {
                        passcodeAlertMessage = "Passcodes do not match."
                        showPasscodeAlert = true
                        return
                    }
                    try? KeychainService.shared.savePasscode(newPasscode)
                    showChangePasscodeSheet = false
                }
                .padding(.bottom, 16)
            }
            .padding(.horizontal, 24)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showChangePasscodeSheet = false }
                }
            }
            .alert("Passcode", isPresented: $showPasscodeAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(passcodeAlertMessage)
            }
        }
    }

    private var unitsSheet: some View {
        NavigationStack {
            List {
                Section("Measurement & Currency") {
                    LabeledContent("Energy Unit", value: "Kilowatt-hour (kWh)")
                    LabeledContent("Primary Currency", value: "Sri Lankan Rupee (LKR / Rs.)")
                    LabeledContent("Tariff Engine", value: "CEB Domestic D-1 / D-2 + 2.5% SSCL")
                }
                Section("CEB Progressive Slabs") {
                    LabeledContent("0–30 kWh", value: "Rs. 8.00/kWh · Rs. 150 fixed")
                    LabeledContent("31–60 kWh", value: "Rs. 20.00/kWh · Rs. 300 fixed")
                    LabeledContent("61–90 kWh", value: "Rs. 25.00/kWh · Rs. 400 fixed")
                    LabeledContent("91–180 kWh", value: "Rs. 45.00/kWh · Rs. 1,000 fixed")
                    LabeledContent("> 180 kWh", value: "Rs. 65.00/kWh · Rs. 1,500 fixed")
                }
            }
            .navigationTitle("Units & Tariff")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showUnitsSheet = false }
                }
            }
        }
    }

    private var aboutSheet: some View {
        NavigationStack {
            List {
                Section("EnergyLens") {
                    LabeledContent("Version", value: "1.0 (Coursework)")
                    LabeledContent("Architecture", value: "Protocol MVVM + Core Data")
                    LabeledContent("On-Device AI", value: "Vision OCR + Core ML Regressor")
                    LabeledContent("Sensors", value: "Camera (VisionKit), GPS, Biometrics")
                }
                Section("External APIs") {
                    LabeledContent("Weather", value: "Open-Meteo Geocoding & Forecast")
                    LabeledContent("Cloud Backup", value: "Firebase Auth & Firestore REST")
                }
            }
            .navigationTitle("About EnergyLens")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showAboutSheet = false }
                }
            }
        }
    }

    private func sheetInputField(label: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundColor(EnergyLensTheme.textSecondary)

            TextField(label, text: text)
                .font(.body)
                .foregroundColor(EnergyLensTheme.textPrimary)
                .padding(.bottom, 4)

            Divider().background(EnergyLensTheme.fieldBorder)
        }
    }

    private func prepareEditProfile() {
        editFirstName = navState.firstName
        editLastName = navState.lastName
        editPhone = navState.phone
        editTown = navState.town
        editOccupants = currentUser?.occupants ?? navState.occupants
    }

    private func saveProfile() {
        navState.firstName = editFirstName.trimmingCharacters(in: .whitespacesAndNewlines)
        navState.lastName = editLastName.trimmingCharacters(in: .whitespacesAndNewlines)
        navState.phone = editPhone.trimmingCharacters(in: .whitespacesAndNewlines)
        navState.town = editTown.trimmingCharacters(in: .whitespacesAndNewlines)
        navState.occupants = editOccupants

        if var user = currentUser {
            user.firstName = navState.firstName
            user.lastName = navState.lastName
            user.phone = navState.phone.isEmpty ? nil : navState.phone
            user.town = navState.town.isEmpty ? nil : navState.town
            user.occupants = editOccupants
            try? CoreDataPersistenceRepository.shared.updateUserProfile(user)

            let bills = CoreDataPersistenceRepository.shared.fetchBills(for: user.email)
            let apps = CoreDataPersistenceRepository.shared.fetchAppliances(for: user.email)
            WidgetDataStore.shared.syncFrom(bills: bills, appliances: apps, user: user)

            Task {
                try? await FirebaseRESTService.shared.syncUserProfile(user: user)
            }
        }
    }

    private func performCloudSync() async {
        guard let user = currentUser else {
            cloudSyncStatusMessage = "Sign in with an account to sync with Firebase."
            showCloudSyncAlert = true
            return
        }
        do {
            try await FirebaseRESTService.shared.syncUserProfile(user: user)
            let bills = CoreDataPersistenceRepository.shared.fetchBills(for: user.email)
            for bill in bills {
                try await FirebaseRESTService.shared.syncBill(bill: bill)
            }
            let apps = CoreDataPersistenceRepository.shared.fetchAppliances(for: user.email)
            for app in apps {
                try await FirebaseRESTService.shared.syncAppliance(appliance: app, userEmail: user.email)
            }
            cloudSyncStatusMessage = "Synced profile, \(bills.count) bills, and \(apps.count) appliances to Cloud Firestore."
        } catch {
            cloudSyncStatusMessage = "Sync failed: \(error.localizedDescription)"
        }
        showCloudSyncAlert = true
    }

    private func resetAllData() {
        try? CoreDataPersistenceRepository.shared.resetAllData()
        KeychainService.shared.clearAllSessionCredentials()
        hasRegisteredAccount = false
        lastLoggedInEmail = ""
        navState.resetForSignOut()
        navState.navigate(to: .splash)
    }

    @ViewBuilder
    private func menuRow(
        icon: String,
        iconBg: Color,
        title: String,
        subtitle: String?,
        rightValue: String?,
        showDivider: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(iconBg)
                            .frame(width: 36, height: 36)

                        Image(systemName: icon)
                            .font(.body.weight(.semibold))
                            .foregroundColor(.white)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(EnergyLensTheme.textPrimary)

                        if let sub = subtitle {
                            Text(sub)
                                .font(.caption)
                                .foregroundColor(EnergyLensTheme.textSecondary)
                        }
                    }

                    Spacer()

                    if let rv = rightValue {
                        Text(rv)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(rv == "Active" ? EnergyLensTheme.accentGreen : EnergyLensTheme.textSecondary)
                            .padding(.trailing, 4)
                    }

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.medium))
                        .foregroundColor(EnergyLensTheme.textMuted)
                }
                .padding(.vertical, 14)
                .padding(.horizontal, 16)

                if showDivider {
                    Divider()
                        .padding(.leading, 64)
                        .background(EnergyLensTheme.fieldBorder)
                }
            }
        }
    }
}
