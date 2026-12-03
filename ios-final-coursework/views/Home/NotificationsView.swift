//
//  NotificationsView.swift
//  ios-final-coursework
//

import SwiftUI

public struct NotificationsView: View {
    @EnvironmentObject var navState: AppNavigationState
    @ObservedObject private var weatherService = WeatherService.shared
    @State private var vm = NotificationsViewModel()

    public init() {}

    private var coolingMessage: String {
        let temp = weatherService.tomorrowMaxTemperature ?? weatherService.currentTemperature
        let label = weatherService.tomorrowMaxTemperature != nil ? "Tomorrow" : "Today"
        return "\(label): \(Int(round(temp)))°C. Your cooling appliances may use more energy."
    }

    private var predictionMessage: String {
        guard let p = vm.prediction else {
            return "Save an electricity bill to see your next month forecast."
        }
        return "Next month’s estimated bill is \(p.currency) \(String(format: "%.0f", p.predictedCost)). Your forecast is now \(String(format: "%.0f", p.predictedKWh)) kWh."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CustomBackButton(title: "Home") {
                navState.navigate(to: .home)
            }
            .padding(.top, 12)
            .padding(.bottom, 16)
            .padding(.horizontal, 24)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading) {
                        Text("Notifications")
                            .font(.largeTitle.weight(.bold))
                            .foregroundColor(.white)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(22)
                    .background(EnergyLensTheme.cardGradient)
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)

                    HStack {
                        Text("Inbox")
                            .font(.title3.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textPrimary)

                        Spacer()

                        Button {
                            withAnimation {
                                vm.markAllAsRead(userEmail: navState.email)
                            }
                        } label: {
                            Text(vm.allLiveRead ? "All Read" : "Mark All as Read")
                                .font(.subheadline.weight(.medium))
                                .foregroundColor(vm.allLiveRead ? EnergyLensTheme.textMuted : EnergyLensTheme.accentGreen)
                        }
                        .disabled(vm.allLiveRead)
                        .accessibilityLabel("Mark all notifications as read")
                    }
                    .padding(.top, 4)

                    VStack(spacing: 14) {
                        notificationCard(
                            icon: "sun.haze",
                            iconColor: Color(red: 0.90, green: 0.50, blue: 0.15),
                            title: "High Cooling Demand",
                            message: coolingMessage,
                            meta: "\(vm.allLiveRead ? "Read" : "● Live weather") · \(navState.town.isEmpty ? "Colombo" : navState.town)",
                            bgColor: EnergyLensTheme.alertYellowBg
                        )

                        notificationCard(
                            icon: "chart.line.uptrend.xyaxis",
                            iconColor: EnergyLensTheme.purpleText,
                            title: "Prediction Update",
                            message: predictionMessage,
                            meta: vm.allLiveRead ? "Read · Forecast synced" : "● Live forecast",
                            bgColor: EnergyLensTheme.purpleCardBg
                        )

                        notificationCard(
                            icon: "lightbulb",
                            iconColor: EnergyLensTheme.accentGreen,
                            title: "Energy Saving Tip",
                            message: "Reducing AC usage by 1 hour could save approximately 1.2 kWh/day.",
                            meta: "Read · Daily Efficiency Tip",
                            bgColor: EnergyLensTheme.mintHighlight
                        )

                        ForEach(vm.notifications) { item in
                            notificationCard(
                                icon: "doc.text.fill",
                                iconColor: EnergyLensTheme.accentGreen,
                                title: item.title,
                                message: item.message,
                                meta: "\(item.isRead ? "Read" : "● New") · \(item.createdAt.formatted(date: .abbreviated, time: .shortened))",
                                bgColor: EnergyLensTheme.infoSkyBlueBg
                            )
                        }
                    }

                    Text("The 1.2 kWh/day tip is an illustrative nameplate estimate (1,200 W × 1 hour). Savings simulations use your calibrated bill contribution and progressive CEB slabs.")
                        .font(.caption)
                        .foregroundColor(EnergyLensTheme.textSecondary)
                        .lineSpacing(2)
                        .padding(.top, 6)
                        .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .task {
            await weatherService.fetchWeather(forTown: navState.town)
            await vm.load(
                userEmail: navState.email,
                temperatureC: weatherService.currentTemperature,
                humidityPercent: weatherService.currentHumidity,
                fallbackOccupants: navState.occupants
            )
        }
    }

    @ViewBuilder
    private func notificationCard(
        icon: String,
        iconColor: Color,
        title: String,
        message: String,
        meta: String,
        bgColor: Color
    ) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(iconColor)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(EnergyLensTheme.textPrimary)

                Text(message)
                    .font(.subheadline)
                    .foregroundColor(EnergyLensTheme.textSecondary)
                    .lineSpacing(2)

                Text(meta)
                    .font(.caption.weight(.medium))
                    .foregroundColor(EnergyLensTheme.textSecondary.opacity(0.85))
                    .padding(.top, 2)
            }

            Spacer()
        }
        .padding(18)
        .background(bgColor)
        .cornerRadius(16)
        .accessibilityElement(children: .combine)
    }
}
