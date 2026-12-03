//
//  CreateAccountView.swift
//  ios-final-coursework
//

import SwiftUI

public struct CreateAccountView: View {
    @EnvironmentObject var navState: AppNavigationState
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var authVM = AuthViewModel()
    @StateObject private var locationService = LocationService.shared

    @State private var password: String = ""
    @State private var confirmPassword: String = ""
    @State private var passcodeInput: String = ""

    @AppStorage("hasRegisteredAccount") private var hasRegisteredAccount: Bool = false
    @AppStorage("lastLoggedInEmail") private var lastLoggedInEmail: String = ""

    // Sri Lankan Province, District, and Town Hierarchy (deduplicated)
    private let locationData: [String: [String: [String]]] = [
        "Western": [
            "Colombo": ["Colombo", "Dehiwala-Mount Lavinia", "Moratuwa", "Sri Jayawardenepura Kotte", "Kotte", "Kolonnawa", "Maharagama", "Kesbewa", "Ratmalana", "Homagama", "Kaduwela"],
            "Gampaha": ["Gampaha", "Negombo", "Katunayake", "Ja-Ela", "Wattala", "Minuwangoda", "Kadawatha", "Kiribathgoda"],
            "Kalutara": ["Kalutara", "Panadura", "Horana", "Beruwala", "Aluthgama", "Matugama"]
        ],
        "Central": [
            "Kandy": ["Kandy", "Gampola", "Nawalapitiya", "Katugastota", "Peradeniya", "Kundasale"],
            "Matale": ["Matale", "Dambulla", "Sigiriya", "Galewela"],
            "Nuwara Eliya": ["Nuwara Eliya", "Hatton", "Talawakele", "Maskeliya"]
        ],
        "Southern": [
            "Galle": ["Galle", "Ambalangoda", "Hikkaduwa", "Elpitiya", "Baddegama"],
            "Matara": ["Matara", "Weligama", "Akuressa", "Dickwella"],
            "Hambantota": ["Hambantota", "Tangalle", "Tissamaharama", "Ambalantota"]
        ],
        "Northern": [
            "Jaffna": ["Jaffna", "Chavakachcheri", "Point Pedro", "Nallur", "Valvettithurai"],
            "Mannar": ["Mannar", "Pesalai", "Nanattan"],
            "Vavuniya": ["Vavuniya", "Cheddikulam"],
            "Mullaitivu": ["Mullaitivu", "Puthukkudiyiruppu"],
            "Kilinochchi": ["Kilinochchi", "Paranthan"]
        ],
        "Eastern": [
            "Trincomalee": ["Trincomalee", "Kinniya", "Kantale"],
            "Batticaloa": ["Batticaloa", "Kattankudy", "Eravur", "Valaichchenai"],
            "Ampara": ["Ampara", "Kalmunai", "Sammanthurai", "Akkaraipattu"]
        ],
        "North Western": [
            "Kurunegala": ["Kurunegala", "Kuliyapitiya", "Pannala", "Nikaweratiya"],
            "Puttalam": ["Puttalam", "Chilaw", "Wennappuwa", "Marawila"]
        ],
        "North Central": [
            "Anuradhapura": ["Anuradhapura", "Kekirawa", "Medawachchiya", "Tambuttegama"],
            "Polonnaruwa": ["Polonnaruwa", "Kaduruwela", "Hingurakgoda", "Medirigiriya"]
        ],
        "Uva": [
            "Badulla": ["Badulla", "Bandarawela", "Haputale", "Welimada", "Mahiyanganaya"],
            "Monaragala": ["Monaragala", "Wellawaya", "Bibile", "Kataragama"]
        ],
        "Sabaragamuwa": [
            "Ratnapura": ["Ratnapura", "Embilipitiya", "Pelmadulla", "Balangoda"],
            "Kegalle": ["Kegalle", "Mawanella", "Warakapola", "Rambukkana"]
        ]
    ]

    private var provinces: [String] { Array(locationData.keys).sorted() }
    private var districts: [String] {
        guard let pd = locationData[navState.province] else { return [] }
        return Array(pd.keys).sorted()
    }
    private var towns: [String] {
        guard let pd = locationData[navState.province], let dt = pd[navState.district] else { return [] }
        return dt.sorted()
    }

    public init() {}

    public var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                CustomBackButton(title: "Sign In") {
                    navState.navigate(to: .signIn)
                }
                .padding(.top, 12)
                .padding(.bottom, 20)

                Text("Create Account")
                    .font(.largeTitle.weight(.bold))
                    .foregroundColor(EnergyLensTheme.textPrimary)
                    .padding(.bottom, 6)

                Text("Your household. Your energy, understood.")
                    .font(.subheadline)
                    .foregroundColor(EnergyLensTheme.textSecondary)
                    .padding(.bottom, 26)

                sectionHeader("Identity")

                VStack(spacing: 16) {
                    labeledInputField(label: "First Name", text: $navState.firstName)
                    labeledInputField(label: "Last Name", text: $navState.lastName)
                    labeledInputField(label: "Email", text: $navState.email, keyboard: .emailAddress)
                    labeledInputField(label: "Phone Number", text: $navState.phone, keyboard: .phonePad)

                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Household Occupants (Family Size)")
                                .font(.caption)
                                .foregroundColor(EnergyLensTheme.textSecondary)
                            Text("\(navState.occupants) \(navState.occupants == 1 ? "person" : "people")")
                                .font(.body.weight(.semibold))
                                .foregroundColor(EnergyLensTheme.textPrimary)
                        }
                        Spacer()
                        Stepper("", value: $navState.occupants, in: 1...12)
                            .labelsHidden()
                            .accessibilityLabel("Household Occupants")
                            .accessibilityValue("\(navState.occupants)")
                    }
                    .padding(.vertical, 2)
                    Divider().background(EnergyLensTheme.fieldBorder)
                }
                .padding(.bottom, 24)

                HStack {
                    sectionHeader("Location")
                    Spacer()
                    Button {
                        Task {
                            if let town = await locationService.requestCurrentTown(), !town.isEmpty {
                                navState.town = town
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            if locationService.isLocating {
                                ProgressView().scaleEffect(0.75)
                            } else {
                                Image(systemName: "location.fill")
                            }
                            Text("Detect Town (GPS)")
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundColor(EnergyLensTheme.accentGreen)
                    }
                    .accessibilityLabel("Detect current town using GPS")
                }

                VStack(spacing: 16) {
                    dropdownField(label: "Province", selection: $navState.province, options: provinces) { newProvince in
                        if let firstDistrict = locationData[newProvince]?.keys.sorted().first {
                            navState.district = firstDistrict
                            if let firstTown = locationData[newProvince]?[firstDistrict]?.sorted().first {
                                navState.town = firstTown
                            }
                        }
                    }

                    dropdownField(label: "District", selection: $navState.district, options: districts) { newDistrict in
                        if let firstTown = locationData[navState.province]?[newDistrict]?.sorted().first {
                            navState.town = firstTown
                        }
                    }

                    dropdownField(label: "Town", selection: $navState.town, options: towns) { _ in }
                }
                .padding(.bottom, 24)

                sectionHeader("Security")

                VStack(spacing: 16) {
                    secureInputField(label: "Password", text: $password)
                    secureInputField(label: "Confirm Password", text: $confirmPassword)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Passcode (optional, 4–6 digits)")
                            .font(.caption)
                            .foregroundColor(EnergyLensTheme.textSecondary)

                        SecureField("Passcode (default 123456)", text: $passcodeInput)
                            .keyboardType(.numberPad)
                            .font(.body)
                            .foregroundColor(EnergyLensTheme.textPrimary)
                            .padding(.bottom, 4)
                            .onChange(of: passcodeInput) { _, newValue in
                                let digits = String(newValue.filter { $0.isASCII && $0.isNumber }.prefix(6))
                                if digits != newValue { passcodeInput = digits }
                            }

                        Divider().background(EnergyLensTheme.fieldBorder)
                    }
                }
                .padding(.bottom, 8)

                Text("Use at least 8 characters for your password. Your passcode is stored securely in Keychain.")
                    .font(.caption)
                    .foregroundColor(EnergyLensTheme.textSecondary)
                    .padding(.bottom, 28)

                GradientButton(title: authVM.isBusy ? "Creating Account..." : "Create Account") {
                    Task {
                        let success = await authVM.registerAccount(
                            firstName: navState.firstName,
                            lastName: navState.lastName,
                            email: navState.email,
                            phone: navState.phone,
                            province: navState.province,
                            district: navState.district,
                            town: navState.town,
                            occupants: navState.occupants,
                            password: password,
                            confirmPassword: confirmPassword,
                            passcodeInput: passcodeInput,
                            navState: navState
                        )
                        if success {
                            hasRegisteredAccount = true
                            lastLoggedInEmail = navState.email
                            navState.navigate(to: .home)
                        }
                    }
                }
                .disabled(authVM.isBusy)
                .padding(.bottom, 16)

                HStack {
                    Spacer()
                    Text("Already have an account? ")
                        .font(.subheadline)
                        .foregroundColor(EnergyLensTheme.textSecondary)

                    Button {
                        navState.navigate(to: .signIn)
                    } label: {
                        Text("Sign In")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(EnergyLensTheme.accentGreen)
                    }
                    Spacer()
                }
                .padding(.bottom, 32)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: horizontalSizeClass == .regular ? 460 : .infinity)
            .frame(maxWidth: .infinity)
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .alert("Create Account", isPresented: $authVM.showAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(authVM.alertMessage)
        }
    }

    @ViewBuilder
    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundColor(EnergyLensTheme.textSecondary)
            .padding(.bottom, 8)
    }

    @ViewBuilder
    private func labeledInputField(label: String, text: Binding<String>, keyboard: UIKeyboardType = .default) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption)
                .foregroundColor(EnergyLensTheme.textSecondary)

            TextField(label, text: text)
                .keyboardType(keyboard)
                .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
                .autocorrectionDisabled(keyboard == .emailAddress)
                .font(.body)
                .foregroundColor(EnergyLensTheme.textPrimary)
                .padding(.bottom, 4)

            Divider().background(EnergyLensTheme.fieldBorder)
        }
    }

    @ViewBuilder
    private func dropdownField(label: String, selection: Binding<String>, options: [String], onChange: @escaping (String) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption)
                .foregroundColor(EnergyLensTheme.textSecondary)

            Menu {
                ForEach(options, id: \.self) { option in
                    Button(option) {
                        selection.wrappedValue = option
                        onChange(option)
                    }
                }
            } label: {
                HStack {
                    Text(selection.wrappedValue.isEmpty ? "Select \(label)" : selection.wrappedValue)
                        .font(.body)
                        .foregroundColor(selection.wrappedValue.isEmpty ? EnergyLensTheme.textSecondary : EnergyLensTheme.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.medium))
                        .foregroundColor(EnergyLensTheme.textSecondary)
                }
                .padding(.bottom, 4)
            }
            .accessibilityLabel("\(label), \(selection.wrappedValue)")

            Divider().background(EnergyLensTheme.fieldBorder)
        }
    }

    @ViewBuilder
    private func secureInputField(label: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption)
                .foregroundColor(EnergyLensTheme.textSecondary)

            SecureField(label, text: text)
                .font(.body)
                .foregroundColor(EnergyLensTheme.textPrimary)
                .padding(.bottom, 4)

            Divider().background(EnergyLensTheme.fieldBorder)
        }
    }
}
