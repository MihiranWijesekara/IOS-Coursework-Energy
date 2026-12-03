//
//  DomainModels.swift
//  ios-final-coursework
//
//  Unified Sendable domain models mapped to/from Core Data entities,
//  plus the Sri Lankan CEB Domestic D-1/D-2 progressive tariff engine.
//

import Foundation

// MARK: - User Record
public struct UserRecord: Identifiable, Equatable, Sendable {
    public var id: UUID
    public var firstName: String
    public var lastName: String
    public var email: String
    public var phone: String?
    public var province: String?
    public var district: String?
    public var town: String?
    public var occupants: Int
    public var passwordHash: String

    public init(
        id: UUID = UUID(),
        firstName: String,
        lastName: String,
        email: String,
        phone: String? = nil,
        province: String? = nil,
        district: String? = nil,
        town: String? = nil,
        occupants: Int = 3,
        passwordHash: String = ""
    ) {
        self.id = id
        self.firstName = firstName
        self.lastName = lastName
        self.email = email
        self.phone = phone
        self.province = province
        self.district = district
        self.town = town
        self.occupants = max(1, occupants)
        self.passwordHash = passwordHash
    }
}

// MARK: - Appliance Record
public struct ApplianceRecord: Identifiable, Equatable, Sendable {
    public var id: UUID
    public var userEmail: String
    public var name: String
    public var brand: String?
    public var category: String?
    public var powerW: Int
    public var quantity: Int
    public var hoursPerDay: Double
    public var usageMode: String
    public var daysPerWeek: Int?

    public init(
        id: UUID = UUID(),
        userEmail: String = "",
        name: String,
        brand: String? = nil,
        category: String? = nil,
        powerW: Int,
        quantity: Int = 1,
        hoursPerDay: Double,
        usageMode: String = "All day",
        daysPerWeek: Int? = nil
    ) {
        self.id = id
        self.userEmail = userEmail
        self.name = name
        self.brand = brand
        self.category = category
        self.powerW = powerW
        self.quantity = max(1, quantity)
        self.hoursPerDay = hoursPerDay
        self.usageMode = usageMode
        self.daysPerWeek = daysPerWeek
    }

    public var estimatedMonthlyKwh: Double {
        let effectiveDays: Double
        if usageMode == "Weekly" {
            let weeklyDays = Double(daysPerWeek ?? 1)
            effectiveDays = weeklyDays * 4.33
        } else {
            effectiveDays = 30.0
        }
        return (Double(powerW * quantity) * hoursPerDay * effectiveDays) / 1000.0
    }

    public var iconName: String {
        ApplianceCalibrationService.shared.iconForCategory(category ?? name)
    }
}

// MARK: - Unified Electricity Bill Record
public struct BillRecord: Identifiable, Equatable, Sendable {
    public var id: UUID
    public var userEmail: String
    public var billingMonth: String
    public var totalKWh: Double
    public var totalAmount: Double
    public var dueDate: String
    public var providerName: String
    public var scannedDate: Date
    public var periodStart: Date
    public var periodEnd: Date
    public var accountNumber: String
    public var customerName: String
    public var tariffCategory: String
    public var previousBalance: Double
    public var payments: Double
    public var outstandingBalance: Double
    public var outstandingDate: String
    public var readingDate: String
    public var readingReference: String
    public var previousReading: Int?
    public var currentReading: Int?
    public var electricityCharge: Double
    public var sscLevy: Double
    public var monthlyBill: Double
    public var billURL: String
    public var formatTypeRaw: String
    public var currency: String
    public var rawOCRText: String
    public var extractionConfidence: Double
    public var imageData: Data?
    public var isVerified: Bool

    public var hasPreviousBalanceValue: Bool
    public var hasPaymentsValue: Bool
    public var hasOutstandingValue: Bool
    public var hasReadingsValue: Bool
    public var hasEnergyChargeValue: Bool
    public var hasLevyValue: Bool
    public var hasMonthlyBillValue: Bool

    public init(
        id: UUID = UUID(),
        userEmail: String = "",
        billingMonth: String = "",
        totalKWh: Double = 0.0,
        totalAmount: Double = 0.0,
        dueDate: String = "",
        providerName: String = "CEB",
        scannedDate: Date = Date(),
        periodStart: Date = Date(),
        periodEnd: Date = Date(),
        accountNumber: String = "",
        customerName: String = "",
        tariffCategory: String = "",
        previousBalance: Double = 0.0,
        payments: Double = 0.0,
        outstandingBalance: Double = 0.0,
        outstandingDate: String = "",
        readingDate: String = "",
        readingReference: String = "",
        previousReading: Int? = nil,
        currentReading: Int? = nil,
        electricityCharge: Double = 0.0,
        sscLevy: Double = 0.0,
        monthlyBill: Double = 0.0,
        billURL: String = "",
        formatTypeRaw: String = BillFormatType.standard.rawValue,
        currency: String = "LKR",
        rawOCRText: String = "",
        extractionConfidence: Double = 1.0,
        imageData: Data? = nil,
        isVerified: Bool = true,
        hasPreviousBalanceValue: Bool = false,
        hasPaymentsValue: Bool = false,
        hasOutstandingValue: Bool = false,
        hasReadingsValue: Bool = false,
        hasEnergyChargeValue: Bool = false,
        hasLevyValue: Bool = false,
        hasMonthlyBillValue: Bool = false
    ) {
        self.id = id
        self.userEmail = userEmail
        self.billingMonth = billingMonth
        self.totalKWh = totalKWh
        self.totalAmount = totalAmount
        self.dueDate = dueDate
        self.providerName = providerName
        self.scannedDate = scannedDate
        self.periodStart = periodStart
        self.periodEnd = periodEnd
        self.accountNumber = accountNumber
        self.customerName = customerName
        self.tariffCategory = tariffCategory
        self.previousBalance = previousBalance
        self.payments = payments
        self.outstandingBalance = outstandingBalance
        self.outstandingDate = outstandingDate
        self.readingDate = readingDate
        self.readingReference = readingReference
        self.previousReading = previousReading
        self.currentReading = currentReading
        self.electricityCharge = electricityCharge
        self.sscLevy = sscLevy
        self.monthlyBill = monthlyBill
        self.billURL = billURL
        self.formatTypeRaw = formatTypeRaw
        self.currency = currency
        self.rawOCRText = rawOCRText
        self.extractionConfidence = extractionConfidence
        self.imageData = imageData
        self.isVerified = isVerified
        self.hasPreviousBalanceValue = hasPreviousBalanceValue
        self.hasPaymentsValue = hasPaymentsValue
        self.hasOutstandingValue = hasOutstandingValue
        self.hasReadingsValue = hasReadingsValue
        self.hasEnergyChargeValue = hasEnergyChargeValue
        self.hasLevyValue = hasLevyValue
        self.hasMonthlyBillValue = hasMonthlyBillValue
    }

    /// Chronological billing date derived from `readingDate` or `billingMonth`, falling back to `periodEnd`/`scannedDate`.
    public var actualBillingDate: Date {
        if !readingDate.isEmpty, let d = BillExtractionDraft.parseFlexibleDate(readingDate) {
            return d
        }
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone(secondsFromGMT: 0)
        for fmt in ["MMMM yyyy", "MMM yyyy", "yyyy-MM", "MM/yyyy", "MM-yyyy", "yyyy-MM-dd", "dd/MM/yyyy"] {
            df.dateFormat = fmt
            if !billingMonth.isEmpty, let d = df.date(from: billingMonth.trimmingCharacters(in: .whitespacesAndNewlines)) {
                return d
            }
            if !readingDate.isEmpty, let d = df.date(from: readingDate.trimmingCharacters(in: .whitespacesAndNewlines)) {
                return d
            }
        }
        return periodEnd
    }

    public var effectiveMonthlyAmount: Double {
        monthlyBill > 0 ? monthlyBill : totalAmount
    }

    public var currencySymbol: String {
        (currency.uppercased() == "USD" || currency == "$") ? "$" : "Rs."
    }

    public func toDraft() -> BillExtractionDraft {
        var draft = BillExtractionDraft()
        draft.existingBillID = id
        draft.formatType = BillFormatType(rawValue: formatTypeRaw) ?? .standard
        draft.providerName = providerName
        draft.accountNumber = accountNumber
        draft.customerName = customerName
        draft.tariffCategory = tariffCategory
        draft.billingMonth = billingMonth
        draft.readingDate = readingDate
        draft.readingReference = readingReference
        draft.dueDate = dueDate
        draft.previousReading = previousReading.map { "\($0)" } ?? ""
        draft.currentReading = currentReading.map { "\($0)" } ?? ""
        draft.totalKWh = String(format: "%.0f", totalKWh)
        draft.previousBalance = (hasPreviousBalanceValue || previousBalance != 0) ? String(format: "%.2f", previousBalance) : ""
        draft.payments = (hasPaymentsValue || payments != 0) ? String(format: "%.2f", payments) : ""
        draft.outstandingBalance = (hasOutstandingValue || outstandingBalance != 0) ? String(format: "%.2f", outstandingBalance) : ""
        draft.outstandingDate = outstandingDate
        draft.electricityCharge = (hasEnergyChargeValue || electricityCharge != 0) ? String(format: "%.2f", electricityCharge) : ""
        draft.sscLevy = (hasLevyValue || sscLevy != 0) ? String(format: "%.2f", sscLevy) : ""
        draft.monthlyBill = (hasMonthlyBillValue || monthlyBill != 0) ? String(format: "%.2f", monthlyBill) : ""
        draft.totalAmount = String(format: "%.2f", totalAmount)
        draft.billURL = billURL
        draft.currency = currency.isEmpty ? "LKR" : currency
        draft.rawExtractedText = rawOCRText
        draft.isCEBeBillFormat = (draft.formatType == .cebEBill)
        draft.extractionConfidence = Float(extractionConfidence)
        return draft
    }

    public static func formatPeriod(start: Date, end: Date) -> String {
        let f1 = DateFormatter()
        f1.dateFormat = "dd MMM"
        let f2 = DateFormatter()
        f2.dateFormat = "dd MMM yyyy"
        return "\(f1.string(from: start)) – \(f2.string(from: end))"
    }
}

// MARK: - Savings Scenario Record
public struct SavingsScenarioRecord: Identifiable, Equatable, Sendable {
    public var id: UUID
    public var userEmail: String
    public var scenarioTitle: String
    public var applianceName: String
    public var adjustmentType: String
    public var originalHoursPerDay: Double
    public var targetHoursPerDay: Double
    public var estimatedKwhSaved: Double
    public var estimatedLkrSaved: Double
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        userEmail: String = "",
        scenarioTitle: String,
        applianceName: String,
        adjustmentType: String,
        originalHoursPerDay: Double,
        targetHoursPerDay: Double,
        estimatedKwhSaved: Double,
        estimatedLkrSaved: Double,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.userEmail = userEmail
        self.scenarioTitle = scenarioTitle
        self.applianceName = applianceName
        self.adjustmentType = adjustmentType
        self.originalHoursPerDay = originalHoursPerDay
        self.targetHoursPerDay = targetHoursPerDay
        self.estimatedKwhSaved = estimatedKwhSaved
        self.estimatedLkrSaved = estimatedLkrSaved
        self.createdAt = createdAt
    }
}

// MARK: - Prediction Record
public struct PredictionRecord: Identifiable, Equatable, Sendable {
    public var id: UUID
    public var userEmail: String
    public var predictedKwh: Double
    public var predictedBill: Double
    public var predictionDate: Date
    public var usedCoreML: Bool

    public init(
        id: UUID = UUID(),
        userEmail: String = "",
        predictedKwh: Double,
        predictedBill: Double,
        predictionDate: Date = Date(),
        usedCoreML: Bool = true
    ) {
        self.id = id
        self.userEmail = userEmail
        self.predictedKwh = predictedKwh
        self.predictedBill = predictedBill
        self.predictionDate = predictionDate
        self.usedCoreML = usedCoreML
    }
}

// MARK: - Notification Item Record
public struct NotificationItemRecord: Identifiable, Equatable, Sendable {
    public var id: UUID
    public var userEmail: String
    public var title: String
    public var message: String
    public var category: String
    public var isRead: Bool
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        userEmail: String = "",
        title: String,
        message: String,
        category: String = "general",
        isRead: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.userEmail = userEmail
        self.title = title
        self.message = message
        self.category = category
        self.isRead = isRead
        self.createdAt = createdAt
    }
}

// MARK: - Weather Cache Record
public struct WeatherCacheRecord: Identifiable, Equatable, Sendable {
    public var id: UUID
    public var userEmail: String
    public var town: String
    public var date: Date
    public var highTemp: Double?
    public var lowTemp: Double?
    public var humidity: Double
    public var condition: String?
    public var precipProb: Double?

    public init(
        id: UUID = UUID(),
        userEmail: String = "",
        town: String = "Colombo",
        date: Date = Date(),
        highTemp: Double? = nil,
        lowTemp: Double? = nil,
        humidity: Double = 75.0,
        condition: String? = nil,
        precipProb: Double? = nil
    ) {
        self.id = id
        self.userEmail = userEmail
        self.town = town
        self.date = date
        self.highTemp = highTemp
        self.lowTemp = lowTemp
        self.humidity = humidity
        self.condition = condition
        self.precipProb = precipProb
    }
}

// MARK: - Progressive Sri Lankan CEB Domestic Tariff Engine (D-1 / D-2)
public enum CEBTariffCalculator {
    /// Calculates the monthly CEB Domestic (D-1/D-2) bill in LKR including progressive slabs, fixed charge, and 2.5% SSCL.
    public static func estimateDomesticCost(kwh: Double) -> Double {
        let units = max(0.0, kwh)
        if units == 0 { return 0.0 }

        var energyCharge = 0.0
        var fixedCharge = 0.0

        if units <= 60 {
            if units <= 30 {
                energyCharge = units * 8.0
                fixedCharge = 150.0
            } else {
                energyCharge = (30.0 * 8.0) + ((units - 30.0) * 20.0)
                fixedCharge = 300.0
            }
        } else {
            if units <= 90 {
                energyCharge = (60.0 * 16.0) + ((units - 60.0) * 25.0)
                fixedCharge = 400.0
            } else if units <= 180 {
                energyCharge = (60.0 * 16.0) + (30.0 * 25.0) + ((units - 90.0) * 45.0)
                fixedCharge = 1000.0
            } else {
                energyCharge = (60.0 * 16.0) + (30.0 * 25.0) + (90.0 * 45.0) + ((units - 180.0) * 65.0)
                fixedCharge = 1500.0
            }
        }

        let subtotal = energyCharge + fixedCharge
        return subtotal * 1.025 // + 2.5% SSCL
    }

    /// Computes exact marginal cost delta between `beforeTotalKwh` and `afterTotalKwh`.
    /// Positive result means savings; negative result means cost increase.
    public static func marginalDeltaLKR(beforeTotalKwh: Double, afterTotalKwh: Double) -> Double {
        let beforeCost = estimateDomesticCost(kwh: max(0, beforeTotalKwh))
        let afterCost = estimateDomesticCost(kwh: max(0, afterTotalKwh))
        return beforeCost - afterCost
    }

    /// Returns the next lower CEB tariff cliff threshold below `kwh` (180, 90, or 60 kWh) and how many kWh would drop into it.
    public static func tariffCliffInsight(for kwh: Double) -> (threshold: Int, kwhToDrop: Double, currentSlabLabel: String)? {
        guard kwh > 30 else { return nil }
        if kwh > 180 {
            return (180, kwh - 180, "Above 180 kWh (Rs. 65/kWh + Rs. 1,500 fixed)")
        } else if kwh > 90 {
            return (90, kwh - 90, "91–180 kWh (Rs. 45/kWh + Rs. 1,000 fixed)")
        } else if kwh > 60 {
            return (60, kwh - 60, "61–90 kWh (Rs. 25/kWh + Rs. 400 fixed)")
        }
        return nil
    }
}
