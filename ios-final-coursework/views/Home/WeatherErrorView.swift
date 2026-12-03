//
//  WeatherErrorView.swift
//  ios-final-coursework
//

import SwiftUI

public struct WeatherErrorView: View {
    @EnvironmentObject var navState: AppNavigationState
    @State private var cachedWeather: WeatherCacheRecord?

    @ScaledMetric(relativeTo: .largeTitle) private var tempNumberSize: CGFloat = 52

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CustomBackButton(title: "Home") {
                navState.navigate(to: .home)
            }
            .padding(.top, 12)
            .padding(.bottom, 20)
            .padding(.horizontal, 24)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(navState.town.isEmpty ? "Colombo" : navState.town)
                            .font(.largeTitle.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textPrimary)

                        Text("Weather context")
                            .font(.subheadline)
                            .foregroundColor(EnergyLensTheme.textSecondary)
                    }

                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.title3.weight(.semibold))
                            .foregroundColor(EnergyLensTheme.alertYellowText)
                            .padding(.top, 2)

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Weather unavailable")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(EnergyLensTheme.alertYellowText)

                            Text("We couldn’t refresh the Weather API. Showing last cached Core Data reading.")
                                .font(.caption)
                                .foregroundColor(EnergyLensTheme.alertYellowText)
                                .lineSpacing(2)
                        }

                        Spacer()
                    }
                    .padding(16)
                    .background(EnergyLensTheme.alertYellowBg)
                    .cornerRadius(14)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(EnergyLensTheme.alertYellowBorder, lineWidth: 1)
                    )

                    VStack(alignment: .leading, spacing: 8) {
                        Text("LAST-KNOWN TEMPERATURE · CACHED")
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(.white.opacity(0.70))
                            .tracking(0.6)

                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(Int(round(cachedWeather?.highTemp ?? 31.0)))°")
                                .font(.system(size: tempNumberSize, weight: .bold))
                                .foregroundColor(.white)

                            Text("C")
                                .font(.title.weight(.regular))
                                .foregroundColor(.white)
                        }

                        Text("Last-known conditions · \(cachedWeather?.condition ?? "Mostly sunny")")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(EnergyLensTheme.darkNavyCard)
                    .cornerRadius(18)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Tomorrow’s outlook")
                            .font(.headline)
                            .foregroundColor(EnergyLensTheme.textPrimary)

                        Text("Unavailable. Cooling demand guidance will refresh when weather data is available.")
                            .font(.subheadline)
                            .foregroundColor(EnergyLensTheme.textSecondary)
                            .lineSpacing(2)
                    }
                    .padding(.top, 4)

                    Text("Your bill and appliance profiles are still available. Check your connection and try again.")
                        .font(.subheadline)
                        .foregroundColor(EnergyLensTheme.textSecondary)
                        .lineSpacing(2)

                    Spacer(minLength: 40)

                    GradientButton(title: "Try Again") {
                        Task {
                            _ = try? await WeatherService.shared.fetchWeather()
                            navState.navigate(to: .weatherDetails)
                        }
                    }
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .onAppear {
            cachedWeather = CoreDataPersistenceRepository.shared.fetchLatestWeather(for: navState.email)
        }
    }
}
