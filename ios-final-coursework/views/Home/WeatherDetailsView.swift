//
//  WeatherDetailsView.swift
//  ios-final-coursework
//

import SwiftUI

public struct WeatherDetailsView: View {
    @EnvironmentObject var navState: AppNavigationState
    @ObservedObject private var weatherService = WeatherService.shared
    @StateObject private var locationService = LocationService.shared

    @State private var tomorrowTemp: Double?
    @State private var highTemp: Double?
    @State private var lowTemp: Double?
    @State private var rainProb: Int?
    @State private var windSpeed: Double?

    @ScaledMetric(relativeTo: .largeTitle) private var tempNumberSize: CGFloat = 52

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                CustomBackButton(title: "Home") {
                    navState.navigate(to: .home)
                }
                Spacer()
                Button {
                    Task {
                        if let town = await locationService.requestCurrentTown(), !town.isEmpty {
                            navState.town = town
                            await loadWeatherDetails()
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        if locationService.isLocating {
                            ProgressView().scaleEffect(0.75)
                        } else {
                            Image(systemName: "location.fill")
                        }
                        Text("Use GPS")
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(EnergyLensTheme.accentGreen)
                }
                .accessibilityLabel("Detect current location using GPS")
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

                        Text("Weather for your energy decisions")
                            .font(.subheadline)
                            .foregroundColor(EnergyLensTheme.textSecondary)
                    }

                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Current temperature")
                                .font(.subheadline.weight(.medium))
                                .foregroundColor(.white.opacity(0.85))

                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text("\(Int(round(weatherService.currentTemperature)))°")
                                    .font(.system(size: tempNumberSize, weight: .bold))
                                    .foregroundColor(.white)

                                Text("C")
                                    .font(.title.weight(.regular))
                                    .foregroundColor(.white)
                            }
                        }

                        Spacer()

                        Image(systemName: weatherService.weatherIconName)
                            .font(.system(size: 44))
                            .foregroundColor(Color(red: 0.98, green: 0.78, blue: 0.15))
                    }
                    .padding(22)
                    .background(EnergyLensTheme.darkNavyCard)
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)

                    Text(weatherService.conditionDescription)
                        .font(.headline.weight(.bold))
                        .foregroundColor(EnergyLensTheme.textPrimary)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Hourly Forecast")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textPrimary)

                        HStack(spacing: 12) {
                            ForEach(weatherService.hourlyForecast, id: \.time) { slot in
                                VStack(spacing: 8) {
                                    Text(slot.time)
                                        .font(.caption.weight(.medium))
                                        .foregroundColor(EnergyLensTheme.textSecondary)

                                    Image(systemName: slot.icon)
                                        .font(.title2)
                                        .foregroundColor(Color(red: 0.95, green: 0.65, blue: 0.15))
                                        .frame(height: 28)

                                    Text("\(slot.temp)°C")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundColor(EnergyLensTheme.textPrimary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(EnergyLensTheme.cardBackground)
                                .cornerRadius(14)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(EnergyLensTheme.borderSubtle, lineWidth: 1)
                                )
                            }
                        }
                    }

                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Tomorrow")
                                .font(.headline)
                                .foregroundColor(EnergyLensTheme.textPrimary)

                            Text("High \(temperatureText(highTemp)) · Low \(temperatureText(lowTemp))")
                                .font(.caption)
                                .foregroundColor(EnergyLensTheme.textSecondary)
                        }

                        Spacer()

                        Text(temperatureText(tomorrowTemp))
                            .font(.headline)
                            .foregroundColor(EnergyLensTheme.textPrimary)
                    }
                    .padding(16)
                    .background(EnergyLensTheme.cardBackground)
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(EnergyLensTheme.borderSubtle, lineWidth: 1)
                    )

                    HStack {
                        statColumn(label: "Humidity", value: "\(Int(round(weatherService.currentHumidity)))%")
                        Spacer()
                        statColumn(label: "Wind", value: windSpeed.map { "\(Int(round($0))) km/h" } ?? "—")
                        Spacer()
                        statColumn(label: "Rain", value: rainProb.map { "\($0)%" } ?? "—")
                    }
                    .padding(.vertical, 16)
                    .padding(.horizontal, 24)
                    .background(EnergyLensTheme.infoSkyBlueBg)
                    .cornerRadius(16)

                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.title3.weight(.semibold))
                            .foregroundColor(EnergyLensTheme.alertYellowText)
                            .padding(.top, 2)

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("High cooling demand")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(EnergyLensTheme.alertYellowText)

                                Spacer()

                                Text("+\(weatherService.acLoadImpactPercent)% AC Load")
                                    .font(.caption.weight(.bold))
                                    .foregroundColor(EnergyLensTheme.alertYellowText)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(EnergyLensTheme.cardBackground.opacity(0.85))
                                    .clipShape(Capsule())
                            }

                            Text("Current \(Int(round(weatherService.currentTemperature)))°C temperature and \(Int(round(weatherService.currentHumidity)))% humidity elevate household AC load by +\(weatherService.acLoadImpactPercent)%.")
                                .font(.caption)
                                .foregroundColor(EnergyLensTheme.alertYellowText)
                                .lineSpacing(2)
                        }
                    }
                    .padding(16)
                    .background(EnergyLensTheme.alertYellowBg)
                    .cornerRadius(14)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(EnergyLensTheme.alertYellowBorder, lineWidth: 1)
                    )

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Recommended")
                            .font(.headline)
                            .foregroundColor(EnergyLensTheme.textPrimary)

                        Text("Use AC at 24–26°C or reduce usage by 1 hour to offset the +\(weatherService.acLoadImpactPercent)% climate impact.")
                            .font(.subheadline)
                            .foregroundColor(EnergyLensTheme.textPrimary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(EnergyLensTheme.cardBackground)
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(EnergyLensTheme.borderSubtle, lineWidth: 1)
                    )

                    Text("Weather API context informs recommendations; it does not measure appliance energy use.")
                        .font(.caption)
                        .foregroundColor(EnergyLensTheme.textSecondary)
                        .lineSpacing(2)
                        .padding(.top, 2)
                        .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .task {
            await loadWeatherDetails()
        }
    }

    private func loadWeatherDetails() async {
        let town = navState.town.isEmpty ? "Colombo" : navState.town
        do {
            let coords = try await weatherService.fetchCoordinates(for: town)
            let forecast = try await weatherService.fetchWeather(latitude: coords.lat, longitude: coords.lon)
            if let daily = forecast.daily {
                withAnimation {
                    if daily.temperature2mMax.count > 1 {
                        self.highTemp = daily.temperature2mMax[1]
                        self.lowTemp = daily.temperature2mMin[1]
                        self.tomorrowTemp = daily.temperature2mMax[1]
                    }
                    if let precipArray = daily.precipitationProbabilityMax, precipArray.count > 1 {
                        self.rainProb = precipArray[1]
                    }
                }
            }
            if let current = forecast.current {
                withAnimation {
                    self.windSpeed = current.windSpeed10m
                }
            }
        } catch {
            _ = try? await weatherService.fetchWeather()
        }
    }

    private func temperatureText(_ temperature: Double?) -> String {
        guard let temperature else { return "—" }
        return "\(Int(round(temperature)))°C"
    }

    @ViewBuilder
    private func statColumn(label: String, value: String) -> some View {
        VStack(spacing: 6) {
            Text(label)
                .font(.caption)
                .foregroundColor(EnergyLensTheme.infoSkyBlueText)

            Text(value)
                .font(.headline.weight(.bold))
                .foregroundColor(EnergyLensTheme.textPrimary)
        }
    }
}
