//
//  SplashScreenView.swift
//  ios-final-coursework
//

import SwiftUI

public struct SplashScreenView: View {
    @EnvironmentObject var navState: AppNavigationState
    @AppStorage("hasRegisteredAccount") private var hasRegisteredAccount: Bool = false
    @AppStorage("lastLoggedInEmail") private var lastLoggedInEmail: String = ""

    public init() {}

    /// First launch -> Create Account; returning user -> load profile (including occupants) and unlock.
    private func routeAfterSplash() {
        let users = CoreDataPersistenceRepository.shared.allUsers()
        if users.isEmpty && !hasRegisteredAccount {
            navState.firstName = ""
            navState.lastName = ""
            navState.email = ""
            navState.phone = ""
            navState.occupants = 3
            withAnimation(.easeInOut(duration: 0.35)) {
                navState.navigate(to: .createAccount)
            }
            return
        }

        let returningUser = users.first { $0.email.lowercased() == lastLoggedInEmail.lowercased() } ?? users.first
        if let user = returningUser {
            navState.firstName = user.firstName
            navState.lastName = user.lastName
            navState.email = user.email
            navState.phone = user.phone ?? ""
            navState.province = user.province ?? navState.province
            navState.district = user.district ?? navState.district
            navState.town = user.town ?? navState.town
            navState.occupants = max(1, user.occupants)
            withAnimation(.easeInOut(duration: 0.35)) {
                navState.navigate(to: .secureData)
            }
        } else {
            withAnimation(.easeInOut(duration: 0.35)) {
                navState.navigate(to: .signIn)
            }
        }
    }

    public var body: some View {
        ZStack {
            Image("backgroundImageSplash")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .accessibilityHidden(true)

            VStack {
                Spacer()

                VStack(spacing: 24) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(EnergyLensTheme.logoSkyBlue)
                            .frame(width: 96, height: 96)

                        Image(systemName: "bolt")
                            .font(.largeTitle)
                            .foregroundColor(Color(red: 0.07, green: 0.09, blue: 0.12))
                    }
                    .padding(.top, 16)

                    VStack(spacing: 8) {
                        Text("EnergyLens")
                            .font(.largeTitle.weight(.bold))
                            .foregroundColor(.white)

                        Text("Smart energy management.")
                            .font(.body)
                            .foregroundColor(.white.opacity(0.95))
                    }
                    .padding(.bottom, 16)
                }
                .frame(maxWidth: 420)
                .padding(.vertical, 40)
                .padding(.horizontal, 28)
                .background(EnergyLensTheme.cardGradient)
                .cornerRadius(34)
                .shadow(color: Color.black.opacity(0.18), radius: 18, x: 0, y: 10)
                .padding(.horizontal, 30)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("EnergyLens. Smart energy management.")

                Spacer()

                Text("Analyze. Predict. Save.")
                    .font(.headline.weight(.medium))
                    .foregroundColor(.white)
                    .padding(.bottom, 36)
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(2.0))
            routeAfterSplash()
        }
    }
}
