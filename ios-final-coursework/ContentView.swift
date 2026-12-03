//
//  ContentView.swift
//  ios-final-coursework
//
//  Adaptive Root Shell:
//  - Auth/Splash screens run full-screen (centered maxWidth 460 on iPad)
//  - Compact (iPhone): TabView + NavigationStack with native swipe-back
//  - Regular (iPad): NavigationSplitView sidebar + detail pane
//

import SwiftUI

public struct ContentView: View {
    @StateObject private var navState = AppNavigationState()
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("hasRegisteredAccount") private var hasRegisteredAccount: Bool = false

    public init() {}

    private var isAuthOrSplashScreen: Bool {
        switch navState.currentScreen {
        case .splash, .createAccount, .signIn, .secureData:
            return true
        default:
            return false
        }
    }

    public var body: some View {
        Group {
            if isAuthOrSplashScreen {
                screenContent(for: navState.currentScreen)
            } else if horizontalSizeClass == .regular {
                iPadSplitShell
            } else {
                iPhoneTabShell
            }
        }
        .environmentObject(navState)
        .environment(navState)
        .onChange(of: scenePhase) { _, newPhase in
            // Auto-lock when returning from background if user has registered and is authenticated
            if newPhase == .background && navState.isAuthenticated && hasRegisteredAccount {
                navState.isAuthenticated = false
                navState.navigate(to: .secureData)
            }
        }
    }

    // MARK: - iPhone Shell (TabView + NavigationStack)

    private var iPhoneTabShell: some View {
        VStack(spacing: 0) {
            NavigationStack {
                screenContent(for: navState.currentScreen)
                    .toolbar(.hidden, for: .navigationBar)
            }
        }
    }

    // MARK: - iPad Shell (NavigationSplitView Sidebar)

    private var iPadSplitShell: some View {
        NavigationSplitView {
            List(MainTab.allCases, selection: Binding(
                get: { navState.selectedTab },
                set: { newTab in
                    guard let newTab else { return }
                    navState.selectedTab = newTab
                    switch newTab {
                    case .home: navState.navigate(to: .home)
                    case .analysis: navState.navigate(to: .analysis)
                    case .savings: navState.navigate(to: .savingsSimulator)
                    case .profile: navState.navigate(to: .profile)
                    }
                }
            )) { tab in
                Label(tab.rawValue, systemImage: tab.iconName)
                    .font(.body.weight(.medium))
                    .tag(tab)
            }
            .navigationTitle("EnergyLens")
        } detail: {
            NavigationStack {
                screenContent(for: navState.currentScreen)
                    .toolbar(.hidden, for: .navigationBar)
            }
        }
        .navigationSplitViewStyle(.balanced)
    }

    @ViewBuilder
    private func screenContent(for screen: AppScreen) -> some View {
        switch screen {
        case .splash:
            SplashScreenView()
        case .createAccount:
            CreateAccountView()
        case .signIn:
            SignInView()
        case .secureData:
            SecureDataView()
        case .home:
            HomeDashboardView()
        case .analysis:
            AnalysisView()
        case .billAnalysis:
            BillAnalysisView()
        case .selectBillImage:
            SelectBillImageView()
        case .scanningBill:
            ScanningBillView()
        case .reviewBill:
            ReviewBillView()
        case .billAnalysisResult:
            BillAnalysisResultView()
        case .billHistory:
            BillHistoryView()
        case .billDetail:
            BillDetailView(billId: navState.selectedBillId)
        case .consumptionBreakdown:
            ConsumptionBreakdownView()
        case .appliances:
            AppliancesView()
        case .addAppliance:
            AddApplianceView()
        case .applianceDetail:
            ApplianceDetailView(applianceId: navState.selectedApplianceId)
        case .weatherDetails:
            WeatherDetailsView()
        case .nextMonthPrediction:
            NextMonthPredictionView()
        case .whyThisPrediction:
            WhyThisPredictionView()
        case .savingsSimulator:
            SavingsSimulatorView()
        case .simulationResult:
            SimulationResultView()
        case .addScenarioModal:
            AddScenarioModalView()
        case .profile:
            ProfileView()
        case .notifications:
            NotificationsView()
        case .billHistoryEmpty:
            BillHistoryEmptyView()
        case .appliancesEmpty:
            AppliancesEmptyView()
        case .notificationsEmpty:
            NotificationsEmptyView()
        case .predictionEmpty:
            PredictionEmptyView()
        case .weatherError:
            WeatherErrorView()
        case .billScanError:
            BillScanErrorView()
        case .homeSkeleton:
            HomeSkeletonView()
        }
    }
}
