//
//  BillAnalysisView.swift
//  ios-final-coursework
//

import SwiftUI

public struct BillAnalysisView: View {
    @EnvironmentObject var navState: AppNavigationState
    @State private var bills: [BillRecord] = []

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CustomBackButton(title: "Analysis") {
                navState.navigate(to: .analysis)
            }
            .padding(.top, 12)
            .padding(.bottom, 20)
            .padding(.horizontal, 24)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Bill Analysis")
                            .font(.largeTitle.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textPrimary)

                        Text("Turn your electricity bill into a clearer picture of\nyour household energy.")
                            .font(.subheadline)
                            .foregroundColor(EnergyLensTheme.textSecondary)
                            .lineSpacing(2)
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Image(systemName: "viewfinder")
                            .font(.title.weight(.medium))
                            .foregroundColor(.white)

                        Text("Read your bill automatically")
                            .font(.headline.weight(.bold))
                            .foregroundColor(.white)

                        Text("Choose a bill image or scan with VisionKit. Apple Vision recognises the text and extracts your billing period, readings and amount.")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.92))
                            .lineSpacing(2)

                        Text("You review and edit the values before they are used in your analysis.")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.78))
                            .lineSpacing(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(22)
                    .background(EnergyLensTheme.cardGradient)
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Most recent bill")
                            .font(.headline.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textPrimary)

                        if let latest = bills.first {
                            Button {
                                navState.navigate(to: .billAnalysisResult)
                            } label: {
                                HStack(alignment: .center) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(latest.billingMonth.isEmpty ? "Recent Bill" : latest.billingMonth)
                                            .font(.headline)
                                            .foregroundColor(EnergyLensTheme.accentGreen)
                                        Text("\(Int(round(latest.totalKWh))) kWh")
                                            .font(.caption)
                                            .foregroundColor(EnergyLensTheme.textSecondary)
                                    }

                                    Spacer()

                                    Text("\(latest.currencySymbol) \(String(format: "%.2f", latest.effectiveMonthlyAmount))")
                                        .font(.headline)
                                        .foregroundColor(EnergyLensTheme.accentGreen)
                                }
                                .padding(.vertical, 16)
                                .padding(.horizontal, 18)
                                .background(EnergyLensTheme.mintHighlight)
                                .cornerRadius(14)
                            }
                        } else {
                            Button {
                                navState.navigate(to: .selectBillImage)
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "doc.badge.plus")
                                        .font(.title2)
                                        .foregroundColor(EnergyLensTheme.accentGreen)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("No bills imported yet")
                                            .font(.subheadline.weight(.bold))
                                            .foregroundColor(EnergyLensTheme.textPrimary)
                                        Text("Import your electricity bill to see your real consumption")
                                            .font(.caption)
                                            .foregroundColor(EnergyLensTheme.textSecondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundColor(EnergyLensTheme.textSecondary)
                                }
                                .padding(16)
                                .background(EnergyLensTheme.secondarySurface)
                                .cornerRadius(14)
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(EnergyLensTheme.borderSubtle, lineWidth: 1))
                            }
                        }
                    }
                    .padding(.top, 6)

                    Spacer(minLength: 40)

                    VStack(spacing: 12) {
                        GradientButton(title: "Import Electricity Bill") {
                            navState.navigate(to: .selectBillImage)
                        }

                        OutlineButton(title: "View Bill History") {
                            navState.navigate(to: .billHistory)
                        }
                    }
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
        .onAppear {
            bills = CoreDataPersistenceRepository.shared.fetchBills(for: navState.email)
        }
    }
}
