//
//  SignInView.swift
//  ios-final-coursework
//

import SwiftUI

public struct SignInView: View {
    @EnvironmentObject var navState: AppNavigationState
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var authVM = AuthViewModel()

    @AppStorage("hasRegisteredAccount") private var hasRegisteredAccount: Bool = false
    @AppStorage("lastLoggedInEmail") private var lastLoggedInEmail: String = ""
    @State private var email: String = ""
    @State private var password: String = ""

    public init() {}

    public var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                CustomBackButton(title: "Welcome") {
                    navState.navigate(to: .splash)
                }
                .padding(.top, 12)
                .padding(.bottom, 24)

                Text("Sign In")
                    .font(.largeTitle.weight(.bold))
                    .foregroundColor(EnergyLensTheme.textPrimary)
                    .padding(.bottom, 8)

                Text("Access your EnergyLens account to monitor your energy usage and insights.")
                    .font(.subheadline)
                    .foregroundColor(EnergyLensTheme.textSecondary)
                    .lineSpacing(2)
                    .padding(.bottom, 36)

                VStack(alignment: .leading, spacing: 3) {
                    Text("Email")
                        .font(.caption)
                        .foregroundColor(EnergyLensTheme.textSecondary)

                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.body)
                        .foregroundColor(EnergyLensTheme.textPrimary)
                        .padding(.bottom, 4)

                    Divider().background(EnergyLensTheme.fieldBorder)
                }
                .padding(.bottom, 24)

                VStack(alignment: .leading, spacing: 3) {
                    Text("Password")
                        .font(.caption)
                        .foregroundColor(EnergyLensTheme.textSecondary)

                    SecureField("Password", text: $password)
                        .font(.body)
                        .foregroundColor(EnergyLensTheme.textPrimary)
                        .padding(.bottom, 4)

                    Divider().background(EnergyLensTheme.fieldBorder)
                }
                .padding(.bottom, 12)

                HStack {
                    Spacer()
                    Button {
                        Task { await authVM.sendPasswordReset(email: email) }
                    } label: {
                        Text("Forgot Password?")
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(EnergyLensTheme.accentGreen)
                    }
                    .accessibilityLabel("Forgot Password")
                    .accessibilityHint("Sends a password reset email via Firebase Auth")
                }
                .padding(.bottom, 32)

                HStack {
                    Spacer()
                    Text("Don't have an account? ")
                        .font(.subheadline)
                        .foregroundColor(EnergyLensTheme.textSecondary)

                    Button {
                        navState.navigate(to: .createAccount)
                    } label: {
                        Text("Create Account")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(EnergyLensTheme.accentGreen)
                    }
                    Spacer()
                }
                .padding(.bottom, 18)

                VStack(spacing: 12) {
                    GradientButton(title: authVM.isBusy ? "Signing In..." : "Sign In") {
                        Task {
                            let success = await authVM.signIn(email: email, password: password, navState: navState)
                            if success {
                                hasRegisteredAccount = true
                                lastLoggedInEmail = navState.email
                                navState.navigate(to: .home)
                            }
                        }
                    }
                    .disabled(authVM.isBusy)

                    OutlineButton(title: "Sign In with Face ID") {
                        navState.navigate(to: .secureData)
                    }
                }
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: horizontalSizeClass == .regular ? 460 : .infinity)
            .frame(maxWidth: .infinity)
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .onAppear {
            if email.isEmpty { email = lastLoggedInEmail }
        }
        .alert("Sign In", isPresented: $authVM.showAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(authVM.alertMessage)
        }
    }
}
