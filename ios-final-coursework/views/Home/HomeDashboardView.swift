//
//  HomeDashboardView.swift
//  ios-final-coursework
//

import SwiftUI

public struct HomeDashboardView: View {
    @EnvironmentObject var navState: AppNavigationState
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var vm = HomeDashboardViewModel()
    @ObservedObject private var sharedWeather = WeatherService.shared

    @ScaledMetric(relativeTo: .largeTitle) private var heroNumberSize: CGFloat = 50

    public init() {}

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        default: return "Good evening"
        }
    }

    private var gridColumns: [GridItem] {
        horizontalSizeClass == .regular
            ? [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)]
            : [GridItem(.flexible())]
    }

    public var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    // Header Bar
                    HStack(alignment: .center) {
                        Text("ENERGYLENS")
                            .font(.caption.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textSecondary)
                            .tracking(0.8)

                        Spacer()

                        Button {
                            navState.navigate(to: .profile)
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(EnergyLensTheme.infoSkyBlueBg)
                                    .frame(width: 34, height: 34)
                                Text(navState.initials)
                                    .font(.caption.weight(.bold))
                                    .foregroundColor(EnergyLensTheme.textPrimary)
                            }
                        }
                        .accessibilityLabel("Profile, \(navState.firstName)")

                        Button {
                            navState.navigate(to: .notifications)
                        } label: {
                            Image(systemName: "bell")
                                .font(.title3)
                                .foregroundColor(EnergyLensTheme.textPrimary)
                                .padding(.leading, 12)
                        }
                        .accessibilityLabel("Notifications")
                    }
                    .padding(.top, 12)

                    // Greeting
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(greeting), \(navState.firstName.isEmpty ? "User" : navState.firstName)")
                            .font(.title2.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textPrimary)

                        Text("Home")
                            .font(.subheadline)
                            .foregroundColor(EnergyLensTheme.textSecondary)
                    }
                    .padding(.bottom, 2)

                    // Main Highlight Card: THIS MONTH
                    Button {
                        navState.navigate(to: vm.hasAnyBill ? .billAnalysisResult : .billHistoryEmpty)
                    } label: {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text(vm.latestBillData.headerMonth)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                                    .tracking(0.6)

                                Spacer()

                                Text(vm.hasAnyBill ? "Imported bill" : "No bill")
                                    .font(.caption.weight(.medium))
                                    .foregroundColor(Color(red: 0.65, green: 0.88, blue: 0.76))
                            }

                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text(String(format: "%.0f", vm.latestBillData.kwh))
                                    .font(.system(size: heroNumberSize, weight: .bold))
                                    .foregroundColor(.white)

                                Text("kWh")
                                    .font(.title3)
                                    .foregroundColor(.white)
                            }

                            Text(vm.latestBillData.amountText)
                                .font(.title2.weight(.bold))
                                .foregroundColor(.white)

                            Text(vm.latestBillData.comparisonText)
                                .font(.footnote)
                                .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(20)
                        .background(EnergyLensTheme.cardGradient)
                        .cornerRadius(22)
                        .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(vm.latestBillData.headerMonth), \(Int(vm.latestBillData.kwh)) kilowatt hours, \(vm.latestBillData.amountText), \(vm.latestBillData.comparisonText)")

                    // Adaptive Grid for iPhone (1 col) & iPad (2 col)
                    LazyVGrid(columns: gridColumns, spacing: 14) {
                        // Next Month Forecast Card
                        Button {
                            navState.navigate(to: .nextMonthPrediction)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: "chart.line.uptrend.xyaxis")
                                    .font(.title3)
                                    .foregroundColor(EnergyLensTheme.textSecondary)
                                    .frame(width: 24)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(vm.prediction.map { "Next month · \(String(format: "%.0f", $0.predictedKWh)) kWh" } ?? "Next month · no forecast yet")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundColor(EnergyLensTheme.textPrimary)

                                    Text(vm.prediction.map { "Estimated \($0.currency) \(String(format: "%.0f", $0.predictedCost)) · \($0.usedCoreML ? "Core ML" : "regression") forecast" } ?? "Import a bill to generate a forecast")
                                        .font(.caption)
                                        .foregroundColor(EnergyLensTheme.textSecondary)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundColor(EnergyLensTheme.textMuted)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                            .background(EnergyLensTheme.cardBackground)
                            .cornerRadius(16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(EnergyLensTheme.borderSubtle, lineWidth: 1)
                            )
                        }

                        // Live Weather Card
                        Button {
                            navState.navigate(to: vm.weatherFetchFailed ? .weatherError : .weatherDetails)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: vm.weatherIcon)
                                    .font(.title3)
                                    .foregroundColor(EnergyLensTheme.textSecondary)
                                    .frame(width: 24)

                                VStack(alignment: .leading, spacing: 3) {
                                    if let temp = vm.weatherTemp {
                                        Text("\(vm.weatherCondition) · \(Int(round(temp)))°C")
                                            .font(.subheadline.weight(.bold))
                                            .foregroundColor(EnergyLensTheme.textPrimary)
                                    } else {
                                        Text(vm.weatherCondition)
                                            .font(.subheadline.weight(.bold))
                                            .foregroundColor(EnergyLensTheme.textPrimary)
                                    }

                                    Text("\(navState.town.isEmpty ? "Colombo" : navState.town) · \(vm.weatherAdvice)")
                                        .font(.caption)
                                        .foregroundColor(EnergyLensTheme.textSecondary)
                                        .lineLimit(1)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundColor(EnergyLensTheme.textMuted)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                            .background(EnergyLensTheme.cardBackground)
                            .cornerRadius(16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(EnergyLensTheme.borderSubtle, lineWidth: 1)
                            )
                        }

                        // Cool Thoughtfully Card
                        Button {
                            navState.navigate(to: .savingsSimulator)
                        } label: {
                            HStack(alignment: .top, spacing: 14) {
                                Image(systemName: "lightbulb")
                                    .font(.title3)
                                    .foregroundColor(EnergyLensTheme.accentGreen)
                                    .frame(width: 24)

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Cool thoughtfully")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundColor(EnergyLensTheme.textPrimary)

                                    Text("Set your AC to 24–26°C. Try a shorter schedule in Savings.")
                                        .font(.caption)
                                        .foregroundColor(EnergyLensTheme.textSecondary)
                                        .lineSpacing(2)
                                        .multilineTextAlignment(.leading)
                                }

                                Spacer()
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                            .background(EnergyLensTheme.mintHighlight)
                            .cornerRadius(16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(EnergyLensTheme.accentGreen.opacity(0.25), lineWidth: 1)
                            )
                        }

                        // Import Electricity Bill Card
                        Button {
                            navState.navigate(to: .billAnalysis)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: "viewfinder")
                                    .font(.title3)
                                    .foregroundColor(EnergyLensTheme.textSecondary)
                                    .frame(width: 24)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Import Electricity Bill")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundColor(EnergyLensTheme.textPrimary)

                                    Text("Add a new bill to your history")
                                        .font(.caption)
                                        .foregroundColor(EnergyLensTheme.textSecondary)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundColor(EnergyLensTheme.textMuted)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                            .background(EnergyLensTheme.cardBackground)
                            .cornerRadius(16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(EnergyLensTheme.borderSubtle, lineWidth: 1)
                            )
                        }
                    }

                    GradientButton(title: "View Analysis") {
                        navState.navigate(to: .analysis)
                    }
                    .padding(.top, 4)
                    .padding(.bottom, 20)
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
        .task(id: navState.email) {
            await vm.refreshData(userEmail: navState.email, fallbackOccupants: navState.occupants)
            await vm.loadLiveWeather(town: navState.town, userEmail: navState.email)
        }
        .onReceive(NotificationCenter.default.publisher(for: .energyLensDataDidChange)) { _ in
            Task {
                await vm.refreshData(userEmail: navState.email, fallbackOccupants: navState.occupants)
            }
        }
    }
}
