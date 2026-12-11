//
//  NavigationModel.swift
//  ios-final-coursework
//
//  Centralized navigation and session state for EnergyLens.
//

import SwiftUI
import Combine
import Observation

public enum AppScreen: String, CaseIterable, Identifiable, Hashable {
    case splash = "1. Splash"
    case createAccount = "2. Create Account"
    case signIn = "3. Sign In"
    case secureData = "4. Secure Data"

    case home = "6. Home"
    case analysis = "7. Analysis"
    case billAnalysis = "8. Bill Analysis"
    case selectBillImage = "9. Select Bill"
    case scanningBill = "10. Scanning Bill"
    case reviewBill = "11. Review Bill"
    case billAnalysisResult = "12. Analysis Result"
    case billHistory = "13. Bill History"
    case consumptionBreakdown = "14. Breakdown"
    case appliances = "15. Appliances"
    case addAppliance = "16. Add Appliance"
    case applianceDetail = "17. Appliance Detail"
    case weatherDetails = "18. Weather Details"
    case nextMonthPrediction = "19. Prediction"
    case whyThisPrediction = "20. Why Prediction"
    case savingsSimulator = "21. Savings Simulator"
    case simulationResult = "22. Simulation Result"
    case addScenarioModal = "23. Add Scenario"
    case profile = "25. Profile"
    case notifications = "26. Notifications"
    case billHistoryEmpty = "27. Bill History (Empty)"
    case appliancesEmpty = "28. Appliances (Empty)"
    case notificationsEmpty = "29. Notifications (Empty)"
    case predictionEmpty = "30. Prediction (Empty)"
    case weatherError = "31. Weather (Offline)"
    case billScanError = "32. Bill (Unreadable)"
    case homeSkeleton = "33. Home (Loading)"
    case billDetail = "34. Bill Details"

    public var id: String { rawValue }
}

public enum MainTab: String, CaseIterable, Identifiable {
    case home = "Home"
    case analysis = "Analysis"
    case savings = "Savings"
    case profile = "Profile"

    public var id: String { rawValue }

    public var iconName: String {
        switch self {
        case .home: return "house.fill"
        case .analysis: return "chart.bar.fill"
        case .savings: return "slider.horizontal.3"
        case .profile: return "person.fill"
        }
    }
}

public final class AppNavigationState: ObservableObject, Observable {
    @Published public var currentScreen: AppScreen = .splash
    @Published public var selectedTab: MainTab = .home

    // Auth and User State
    @Published public var firstName: String = ""
    @Published public var lastName: String = ""
    @Published public var email: String = ""
    @Published public var phone: String = ""
    @Published public var province: String = "Western"
    @Published public var district: String = "Colombo"
    @Published public var town: String = "Colombo"
    @Published public var occupants: Int = 3

    /// Initials derived from the user's first and last name (e.g. "AM").
    public var initials: String {
        let f = firstName.trimmingCharacters(in: .whitespacesAndNewlines).first.map { String($0) } ?? ""
        let l = lastName.trimmingCharacters(in: .whitespacesAndNewlines).first.map { String($0) } ?? ""
        let result = (f + l).uppercased()
        return result.isEmpty ? "?" : result
    }

    @Published public var enteredPasscode: String = ""
    @Published public var isAuthenticated: Bool = false

    // Bill Data and Simulator State
    @Published public var selectedAppliance: String = "Air Conditioner"
    @Published public var selectedApplianceId: UUID? = nil
    @Published public var editingApplianceId: UUID? = nil
    @Published public var isFirstTimeApplianceSetup: Bool = false
    @Published public var simulationHours: Double = 4.0
    @Published public var currentAcHours: Double = 6.0

    // Extracted OCR Bill State
    @Published public var selectedBillImage: UIImage? = nil
    @Published public var extractedBillData: ExtractedBillData = .sample
    @Published public var latestExtractedBill: ExtractedBillData = .sample
    @Published public var selectedBillId: UUID? = nil
    @Published public var currentBillDraft: BillExtractionDraft = BillExtractionDraft()
    @Published public var lastOCRWarningMessage: String? = nil
    @Published public var shouldOpenManualEntryModal: Bool = false

    public var selectedApplianceID: UUID? {
        get { selectedApplianceId }
        set { selectedApplianceId = newValue }
    }

    private var screenHistory: [AppScreen] = []

    public var navigationStack: [AppScreen] {
        get { screenHistory }
        set { screenHistory = newValue }
    }

    public init() {}

    public func navigate(to screen: AppScreen) {
        if currentScreen != screen {
            screenHistory.append(currentScreen)
        }
        currentScreen = screen
        if screen == .home || screen == .homeSkeleton {
            selectedTab = .home
        } else if screen == .analysis || screen == .consumptionBreakdown || screen == .appliances || screen == .nextMonthPrediction || screen == .billAnalysis || screen == .billHistory {
            selectedTab = .analysis
        } else if screen == .savingsSimulator || screen == .simulationResult {
            selectedTab = .savings
        } else if screen == .profile {
            selectedTab = .profile
        }
    }

    public func navigateBack() {
        if let previous = screenHistory.popLast() {
            currentScreen = previous
        } else {
            currentScreen = .home
        }
    }

    public func resetForSignOut() {
        isAuthenticated = false
        firstName = ""
        lastName = ""
        email = ""
        phone = ""
        occupants = 3
        selectedBillId = nil
        selectedApplianceId = nil
        selectedBillImage = nil
        screenHistory.removeAll()
        WidgetDataStore.shared.clearSnapshot()
    }
}

public typealias NavigationModel = AppNavigationState

private struct NavigationModelKey: EnvironmentKey {
    static let defaultValue: NavigationModel = NavigationModel()
}

extension EnvironmentValues {
    public var navigationModel: NavigationModel {
        get { self[NavigationModelKey.self] }
        set { self[NavigationModelKey.self] = newValue }
    }
}
