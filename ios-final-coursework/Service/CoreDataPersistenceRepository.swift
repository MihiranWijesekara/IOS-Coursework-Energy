//
//  CoreDataPersistenceRepository.swift
//  ios-final-coursework
//
//  User-scoped Core Data repository implementing PersistenceRepositoryProtocol.
//  Every query and mutation is isolated by authenticated userEmail.
//

import Foundation
import CoreData
import CryptoKit

public extension Notification.Name {
    static let energyLensDataDidChange = Notification.Name("EnergyLensDataDidChange")
}

public final class CoreDataPersistenceRepository: PersistenceRepositoryProtocol {
    public static let shared = CoreDataPersistenceRepository(stack: .shared)

    private let stack: CoreDataStack
    private var context: NSManagedObjectContext { stack.viewContext }

    public init(stack: CoreDataStack) {
        self.stack = stack
    }

    private func normalizedEmail(_ email: String) -> String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func notifyChange() {
        NotificationCenter.default.post(name: .energyLensDataDidChange, object: nil)
    }

    // MARK: - Password Hashing

    public static func hashPassword(_ password: String) -> String {
        let digest = SHA256.hash(data: Data(password.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    // MARK: - User CRUD

    public func findUser(email: String) -> UserRecord? {
        let clean = normalizedEmail(email)
        guard !clean.isEmpty else { return nil }
        let request = NSFetchRequest<CDUser>(entityName: "CDUser")
        request.predicate = NSPredicate(format: "email ==[c] %@", clean)
        request.fetchLimit = 1
        guard let entity = (try? context.fetch(request))?.first else { return nil }
        return mapUser(entity)
    }

    public func allUsers() -> [UserRecord] {
        let request = NSFetchRequest<CDUser>(entityName: "CDUser")
        let entities = (try? context.fetch(request)) ?? []
        return entities.map(mapUser)
    }

    public func userExists(email: String) -> Bool {
        findUser(email: email) != nil
    }

    public func login(email: String, password: String) -> UserRecord? {
        guard let user = findUser(email: email) else { return nil }
        return user.passwordHash == Self.hashPassword(password) ? user : nil
    }

    public func createUser(
        firstName: String,
        lastName: String,
        email: String,
        phone: String?,
        province: String?,
        district: String?,
        town: String?,
        occupants: Int,
        password: String
    ) throws -> UserRecord {
        let cleanEmail = normalizedEmail(email)
        let entity = CDUser(context: context)
        entity.id = UUID()
        entity.firstName = firstName.trimmingCharacters(in: .whitespacesAndNewlines)
        entity.lastName = lastName.trimmingCharacters(in: .whitespacesAndNewlines)
        entity.email = cleanEmail
        entity.phone = phone?.trimmedNilIfEmpty
        entity.province = province?.trimmedNilIfEmpty
        entity.district = district?.trimmedNilIfEmpty
        entity.town = town?.trimmedNilIfEmpty
        entity.occupants = Int64(max(1, occupants))
        entity.passwordHash = Self.hashPassword(password)
        try stack.saveContext()
        notifyChange()
        return mapUser(entity)
    }

    public func upsertUserFromCloud(_ user: UserRecord) throws {
        let cleanEmail = normalizedEmail(user.email)
        let request = NSFetchRequest<CDUser>(entityName: "CDUser")
        request.predicate = NSPredicate(format: "email ==[c] %@", cleanEmail)
        request.fetchLimit = 1
        let entity = (try? context.fetch(request))?.first ?? CDUser(context: context)
        if entity.objectID.isTemporaryID {
            entity.id = user.id
        }
        entity.firstName = user.firstName
        entity.lastName = user.lastName
        entity.email = cleanEmail
        entity.phone = user.phone
        entity.province = user.province
        entity.district = user.district
        entity.town = user.town
        entity.occupants = Int64(max(1, user.occupants))
        if !user.passwordHash.isEmpty {
            entity.passwordHash = user.passwordHash
        }
        try stack.saveContext()
        notifyChange()
    }

    public func updateUserProfile(_ user: UserRecord) throws {
        let cleanEmail = normalizedEmail(user.email)
        let request = NSFetchRequest<CDUser>(entityName: "CDUser")
        request.predicate = NSPredicate(format: "email ==[c] %@", cleanEmail)
        request.fetchLimit = 1
        guard let entity = (try? context.fetch(request))?.first else { return }
        entity.firstName = user.firstName
        entity.lastName = user.lastName
        entity.phone = user.phone?.trimmedNilIfEmpty
        entity.province = user.province?.trimmedNilIfEmpty
        entity.district = user.district?.trimmedNilIfEmpty
        entity.town = user.town?.trimmedNilIfEmpty
        entity.occupants = Int64(max(1, user.occupants))
        try stack.saveContext()
        notifyChange()
    }

    public func updatePassword(email: String, newPassword: String) throws {
        let cleanEmail = normalizedEmail(email)
        let request = NSFetchRequest<CDUser>(entityName: "CDUser")
        request.predicate = NSPredicate(format: "email ==[c] %@", cleanEmail)
        request.fetchLimit = 1
        guard let entity = (try? context.fetch(request))?.first else { return }
        entity.passwordHash = Self.hashPassword(newPassword)
        try stack.saveContext()
    }

    // MARK: - Bills (Strictly User-Scoped & Chronological)

    public func fetchBills(for userEmail: String) -> [BillRecord] {
        let clean = normalizedEmail(userEmail)
        guard !clean.isEmpty else { return [] }
        let request = NSFetchRequest<CDElectricityBill>(entityName: "CDElectricityBill")
        request.predicate = NSPredicate(format: "userEmail ==[c] %@", clean)
        let entities = (try? context.fetch(request)) ?? []
        return entities.map(mapBill).sorted { $0.actualBillingDate > $1.actualBillingDate }
    }

    public func fetchBill(by id: UUID, userEmail: String) -> BillRecord? {
        let clean = normalizedEmail(userEmail)
        let request = NSFetchRequest<CDElectricityBill>(entityName: "CDElectricityBill")
        request.predicate = NSPredicate(format: "id == %@ AND userEmail ==[c] %@", id as CVarArg, clean)
        request.fetchLimit = 1
        guard let entity = (try? context.fetch(request))?.first else { return nil }
        return mapBill(entity)
    }

    public func findDuplicateBill(for draft: BillExtractionDraft, userEmail: String) -> BillRecord? {
        let existing = fetchBills(for: userEmail)
        let acct = draft.accountNumber.replacingOccurrences(of: " ", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        let rDate = draft.readingDate.trimmingCharacters(in: .whitespacesAndNewlines)
        let bMonth = draft.billingMonth.trimmingCharacters(in: .whitespacesAndNewlines)

        return existing.first { saved in
            if let editingID = draft.existingBillID, saved.id == editingID {
                return false
            }
            let savedAcct = saved.accountNumber.replacingOccurrences(of: " ", with: "")
            if !acct.isEmpty && !rDate.isEmpty {
                return savedAcct == acct && saved.readingDate == rDate
            }
            if !acct.isEmpty && !bMonth.isEmpty {
                let draftKWh = Double(draft.totalKWh) ?? -1
                return savedAcct == acct && saved.billingMonth.lowercased() == bMonth.lowercased() && abs(saved.totalKWh - draftKWh) < 0.01
            }
            return false
        }
    }

    @discardableResult
    public func saveReviewedBill(
        from draft: BillExtractionDraft,
        userEmail: String,
        imageData: Data?,
        overwriteDuplicateID: UUID?
    ) throws -> BillRecord {
        let cleanEmail = normalizedEmail(userEmail)
        let structured = draft.toExtractedElectricityBill()

        guard let consumption = structured.consumptionUnits, consumption >= 0 else {
            throw BillPersistenceError.missingRequiredFields("Please enter a valid consumption (kWh / Units) value before saving.")
        }

        let resolvedTotalDecimal = structured.totalDue ?? structured.monthlyBill ?? structured.energyCharge
        guard let finalTotalDecimal = resolvedTotalDecimal, finalTotalDecimal >= 0 else {
            throw BillPersistenceError.missingRequiredFields("Please enter a valid Total Due or Monthly Bill amount before saving.")
        }

        let resolvedBillingMonth: String = {
            if let existingMonth = draft.billingMonth.trimmedNilIfEmpty { return existingMonth }
            if let rDate = structured.readingDate {
                let df = DateFormatter()
                df.locale = Locale(identifier: "en_US_POSIX")
                df.dateFormat = "MMMM yyyy"
                return df.string(from: rDate)
            }
            if let rRaw = structured.readingDateRaw { return rRaw }
            let df = DateFormatter()
            df.dateFormat = "MMMM yyyy"
            return df.string(from: Date())
        }()

        let targetID = overwriteDuplicateID ?? draft.existingBillID
        let entity: CDElectricityBill
        if let targetID {
            let req = NSFetchRequest<CDElectricityBill>(entityName: "CDElectricityBill")
            req.predicate = NSPredicate(format: "id == %@ AND userEmail ==[c] %@", targetID as CVarArg, cleanEmail)
            req.fetchLimit = 1
            if let existing = (try? context.fetch(req))?.first {
                entity = existing
            } else {
                entity = CDElectricityBill(context: context)
                entity.id = targetID
            }
        } else {
            entity = CDElectricityBill(context: context)
            entity.id = UUID()
        }

        let rDateObj = structured.readingDate ?? Date()
        let pStart = Calendar.current.date(byAdding: .day, value: -30, to: rDateObj) ?? rDateObj

        entity.userEmail = cleanEmail
        entity.formatTypeRaw = draft.formatType.rawValue
        entity.providerName = structured.provider ?? "CEB"
        entity.accountNumber = structured.accountNumber ?? ""
        entity.customerName = structured.customerName ?? ""
        entity.tariffCategory = structured.tariffCode ?? ""
        entity.billingMonth = resolvedBillingMonth
        entity.readingDate = structured.readingDateRaw ?? draft.readingDate
        entity.readingReference = structured.readingDateSuffix ?? ""
        entity.dueDate = structured.paymentDueDateRaw ?? draft.dueDate
        entity.periodStart = pStart
        entity.periodEnd = rDateObj
        entity.scannedDate = Date()
        entity.previousReading = structured.previousReading.map { NSNumber(value: $0) }
        entity.currentReading = structured.currentReading.map { NSNumber(value: $0) }
        entity.hasReadingsValue = (structured.previousReading != nil || structured.currentReading != nil)
        entity.consumptionKwh = Double(consumption)
        entity.previousBalance = structured.broughtForward.map { NSDecimalNumber(decimal: $0).doubleValue } ?? 0.0
        entity.hasPreviousBalanceValue = (structured.broughtForward != nil)
        entity.payments = structured.payments.map { NSDecimalNumber(decimal: $0).doubleValue } ?? 0.0
        entity.hasPaymentsValue = (structured.payments != nil)
        entity.outstandingBalance = structured.outstandingBalance.map { NSDecimalNumber(decimal: $0).doubleValue } ?? 0.0
        entity.hasOutstandingValue = (structured.outstandingBalance != nil)
        entity.outstandingDate = structured.outstandingDueDateRaw ?? draft.outstandingDate
        entity.electricityCharge = structured.energyCharge.map { NSDecimalNumber(decimal: $0).doubleValue } ?? 0.0
        entity.hasEnergyChargeValue = (structured.energyCharge != nil)
        entity.sscLevy = structured.levyAmount.map { NSDecimalNumber(decimal: $0).doubleValue } ?? 0.0
        entity.hasLevyValue = (structured.levyAmount != nil)
        entity.monthlyBill = structured.monthlyBill.map { NSDecimalNumber(decimal: $0).doubleValue } ?? 0.0
        entity.hasMonthlyBillValue = (structured.monthlyBill != nil)
        entity.totalAmount = NSDecimalNumber(decimal: finalTotalDecimal).doubleValue
        entity.billURL = structured.billURL ?? ""
        entity.currency = structured.currency
        entity.rawOCRText = structured.rawOCRText
        entity.extractionConfidence = Double(structured.extractionConfidence)
        entity.isVerified = true
        if let imageData {
            entity.imageData = imageData
        }

        try stack.saveContext()
        notifyChange()
        return mapBill(entity)
    }

    public func updateBill(_ bill: BillRecord) throws {
        let cleanEmail = normalizedEmail(bill.userEmail)
        let req = NSFetchRequest<CDElectricityBill>(entityName: "CDElectricityBill")
        req.predicate = NSPredicate(format: "id == %@ AND userEmail ==[c] %@", bill.id as CVarArg, cleanEmail)
        req.fetchLimit = 1
        guard let entity = (try? context.fetch(req))?.first else { return }

        entity.accountNumber = bill.accountNumber
        entity.customerName = bill.customerName
        entity.billingMonth = bill.billingMonth
        entity.dueDate = bill.dueDate
        entity.previousReading = bill.previousReading.map { NSNumber(value: $0) }
        entity.currentReading = bill.currentReading.map { NSNumber(value: $0) }
        entity.hasReadingsValue = (bill.previousReading != nil || bill.currentReading != nil)
        entity.consumptionKwh = max(0, bill.totalKWh)
        entity.electricityCharge = bill.electricityCharge
        entity.hasEnergyChargeValue = bill.hasEnergyChargeValue
        entity.sscLevy = bill.sscLevy
        entity.hasLevyValue = bill.hasLevyValue
        entity.outstandingBalance = bill.outstandingBalance
        entity.hasOutstandingValue = bill.hasOutstandingValue
        entity.monthlyBill = bill.monthlyBill
        entity.hasMonthlyBillValue = bill.hasMonthlyBillValue
        entity.totalAmount = bill.totalAmount
        entity.isVerified = true

        try stack.saveContext()
        notifyChange()
    }

    public func deleteBill(id: UUID, userEmail: String) throws {
        let cleanEmail = normalizedEmail(userEmail)
        let req = NSFetchRequest<CDElectricityBill>(entityName: "CDElectricityBill")
        req.predicate = NSPredicate(format: "id == %@ AND userEmail ==[c] %@", id as CVarArg, cleanEmail)
        if let entities = try? context.fetch(req) {
            for entity in entities {
                context.delete(entity)
            }
            try stack.saveContext()
            notifyChange()
        }
    }

    // MARK: - Appliances (Strictly User-Scoped)

    public func fetchAppliances(for userEmail: String) -> [ApplianceRecord] {
        let clean = normalizedEmail(userEmail)
        guard !clean.isEmpty else { return [] }
        let req = NSFetchRequest<CDAppliance>(entityName: "CDAppliance")
        req.predicate = NSPredicate(format: "userEmail ==[c] %@", clean)
        req.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        let entities = (try? context.fetch(req)) ?? []
        return entities.map(mapAppliance)
    }

    public func fetchAppliance(by id: UUID, userEmail: String) -> ApplianceRecord? {
        let clean = normalizedEmail(userEmail)
        let req = NSFetchRequest<CDAppliance>(entityName: "CDAppliance")
        req.predicate = NSPredicate(format: "id == %@ AND userEmail ==[c] %@", id as CVarArg, clean)
        req.fetchLimit = 1
        guard let entity = (try? context.fetch(req))?.first else { return nil }
        return mapAppliance(entity)
    }

    @discardableResult
    public func saveAppliance(_ appliance: ApplianceRecord) throws -> ApplianceRecord {
        let cleanEmail = normalizedEmail(appliance.userEmail)
        let trimmedName = appliance.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw NSError(domain: "ApplianceValidation", code: 1, userInfo: [NSLocalizedDescriptionKey: "Appliance name is required."])
        }
        guard appliance.hoursPerDay > 0 && appliance.hoursPerDay <= 24 else {
            throw NSError(domain: "ApplianceValidation", code: 2, userInfo: [NSLocalizedDescriptionKey: "Hours per day must be between 0.1 and 24."])
        }

        let req = NSFetchRequest<CDAppliance>(entityName: "CDAppliance")
        req.predicate = NSPredicate(format: "id == %@ AND userEmail ==[c] %@", appliance.id as CVarArg, cleanEmail)
        req.fetchLimit = 1
        let entity = (try? context.fetch(req))?.first ?? CDAppliance(context: context)

        entity.id = appliance.id
        entity.userEmail = cleanEmail
        entity.name = trimmedName
        entity.brand = appliance.brand?.trimmedNilIfEmpty
        entity.category = appliance.category?.trimmedNilIfEmpty
        entity.powerW = Int64(max(1, appliance.powerW))
        entity.quantity = Int64(max(1, appliance.quantity))
        entity.hoursPerDay = appliance.hoursPerDay
        let normalizedMode = appliance.usageMode == "Weekly" ? "Weekly" : "All day"
        entity.usageMode = normalizedMode
        entity.daysPerWeek = normalizedMode == "Weekly" ? NSNumber(value: max(1, min(7, appliance.daysPerWeek ?? 1))) : nil

        try stack.saveContext()
        notifyChange()
        return mapAppliance(entity)
    }

    public func deleteAppliance(id: UUID, userEmail: String) throws {
        let clean = normalizedEmail(userEmail)
        let req = NSFetchRequest<CDAppliance>(entityName: "CDAppliance")
        req.predicate = NSPredicate(format: "id == %@ AND userEmail ==[c] %@", id as CVarArg, clean)
        if let entities = try? context.fetch(req) {
            for e in entities { context.delete(e) }
            try stack.saveContext()
            notifyChange()
        }
    }

    @discardableResult
    public func seedDefaultAppliances(for userEmail: String) throws -> [ApplianceRecord] {
        let clean = normalizedEmail(userEmail)
        guard !clean.isEmpty else { return [] }
        let existing = fetchAppliances(for: clean)
        if !existing.isEmpty { return existing }

        let defaults: [(name: String, brand: String?, category: String, powerW: Int, qty: Int, hours: Double, mode: String, days: Int?)] = [
            ("Air Conditioner", "Inverter AC", "Cooling", 1200, 1, 6.0, "All day", nil),
            ("Refrigerator", "Double Door", "Refrigeration", 150, 1, 24.0, "All day", nil),
            ("Ceiling Fans", "KDK", "Ventilation", 75, 3, 8.0, "All day", nil),
            ("LED Lighting", "Philips", "Lighting", 15, 6, 5.0, "All day", nil),
            ("Smart TV", "Samsung", "Entertainment", 100, 1, 4.0, "All day", nil),
            ("Washing Machine", "LG", "Cleaning", 500, 1, 2.0, "Weekly", 3)
        ]

        var result: [ApplianceRecord] = []
        for def in defaults {
            let item = ApplianceRecord(
                userEmail: clean,
                name: def.name,
                brand: def.brand,
                category: def.category,
                powerW: def.powerW,
                quantity: def.qty,
                hoursPerDay: def.hours,
                usageMode: def.mode,
                daysPerWeek: def.days
            )
            result.append(try saveAppliance(item))
        }
        return result
    }

    // MARK: - Savings Scenarios (Strictly User-Scoped)

    public func fetchScenarios(for userEmail: String) -> [SavingsScenarioRecord] {
        let clean = normalizedEmail(userEmail)
        guard !clean.isEmpty else { return [] }
        let req = NSFetchRequest<CDSavingsScenario>(entityName: "CDSavingsScenario")
        req.predicate = NSPredicate(format: "userEmail ==[c] %@", clean)
        req.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: false)]
        let entities = (try? context.fetch(req)) ?? []
        return entities.map(mapScenario)
    }

    @discardableResult
    public func saveScenario(_ scenario: SavingsScenarioRecord) throws -> SavingsScenarioRecord {
        let clean = normalizedEmail(scenario.userEmail)
        let entity = CDSavingsScenario(context: context)
        entity.id = scenario.id
        entity.userEmail = clean
        entity.scenarioTitle = scenario.scenarioTitle
        entity.applianceName = scenario.applianceName
        entity.adjustmentType = scenario.adjustmentType
        entity.originalHoursPerDay = scenario.originalHoursPerDay
        entity.targetHoursPerDay = scenario.targetHoursPerDay
        entity.estimatedKwhSaved = scenario.estimatedKwhSaved
        entity.estimatedLkrSaved = scenario.estimatedLkrSaved
        entity.createdAt = scenario.createdAt
        try stack.saveContext()
        notifyChange()
        return mapScenario(entity)
    }

    public func deleteScenario(id: UUID, userEmail: String) throws {
        let clean = normalizedEmail(userEmail)
        let req = NSFetchRequest<CDSavingsScenario>(entityName: "CDSavingsScenario")
        req.predicate = NSPredicate(format: "id == %@ AND userEmail ==[c] %@", id as CVarArg, clean)
        if let entities = try? context.fetch(req) {
            for e in entities { context.delete(e) }
            try stack.saveContext()
            notifyChange()
        }
    }

    // MARK: - Predictions

    public func fetchPredictions(for userEmail: String) -> [PredictionRecord] {
        let clean = normalizedEmail(userEmail)
        guard !clean.isEmpty else { return [] }
        let req = NSFetchRequest<CDPrediction>(entityName: "CDPrediction")
        req.predicate = NSPredicate(format: "userEmail ==[c] %@", clean)
        req.sortDescriptors = [NSSortDescriptor(key: "predictionDate", ascending: false)]
        let entities = (try? context.fetch(req)) ?? []
        return entities.map { e in
            PredictionRecord(id: e.id, userEmail: e.userEmail, predictedKwh: e.predictedKwh, predictedBill: e.predictedBill, predictionDate: e.predictionDate, usedCoreML: e.usedCoreML)
        }
    }

    public func savePrediction(_ prediction: PredictionRecord) throws {
        let clean = normalizedEmail(prediction.userEmail)
        let entity = CDPrediction(context: context)
        entity.id = prediction.id
        entity.userEmail = clean
        entity.predictedKwh = prediction.predictedKwh
        entity.predictedBill = prediction.predictedBill
        entity.predictionDate = prediction.predictionDate
        entity.usedCoreML = prediction.usedCoreML
        try stack.saveContext()
    }

    // MARK: - Notifications

    public func fetchNotifications(for userEmail: String) -> [NotificationItemRecord] {
        let clean = normalizedEmail(userEmail)
        guard !clean.isEmpty else { return [] }
        let req = NSFetchRequest<CDNotificationItem>(entityName: "CDNotificationItem")
        req.predicate = NSPredicate(format: "userEmail ==[c] %@", clean)
        req.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: false)]
        let entities = (try? context.fetch(req)) ?? []
        return entities.map { e in
            NotificationItemRecord(id: e.id, userEmail: e.userEmail, title: e.title, message: e.message, category: e.category, isRead: e.isRead, createdAt: e.createdAt)
        }
    }

    public func saveNotification(_ notification: NotificationItemRecord) throws {
        let clean = normalizedEmail(notification.userEmail)
        let entity = CDNotificationItem(context: context)
        entity.id = notification.id
        entity.userEmail = clean
        entity.title = notification.title
        entity.message = notification.message
        entity.category = notification.category
        entity.isRead = notification.isRead
        entity.createdAt = notification.createdAt
        try stack.saveContext()
        notifyChange()
    }

    public func markAllNotificationsRead(for userEmail: String) throws {
        let clean = normalizedEmail(userEmail)
        let req = NSFetchRequest<CDNotificationItem>(entityName: "CDNotificationItem")
        req.predicate = NSPredicate(format: "userEmail ==[c] %@ AND isRead == NO", clean)
        if let entities = try? context.fetch(req) {
            for e in entities { e.isRead = true }
            try stack.saveContext()
            notifyChange()
        }
    }

    // MARK: - Weather Cache (Bounded to 7 recent entries per user)

    public func fetchLatestWeather(for userEmail: String) -> WeatherCacheRecord? {
        let clean = normalizedEmail(userEmail)
        let req = NSFetchRequest<CDWeatherCache>(entityName: "CDWeatherCache")
        if !clean.isEmpty {
            req.predicate = NSPredicate(format: "userEmail ==[c] %@", clean)
        }
        req.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
        req.fetchLimit = 1
        guard let e = (try? context.fetch(req))?.first else { return nil }
        return WeatherCacheRecord(
            id: e.id,
            userEmail: e.userEmail,
            town: e.town,
            date: e.date,
            highTemp: e.highTemp?.doubleValue,
            lowTemp: e.lowTemp?.doubleValue,
            humidity: e.humidity,
            condition: e.condition,
            precipProb: e.precipProb?.doubleValue
        )
    }

    public func saveWeatherCache(_ weather: WeatherCacheRecord) throws {
        let clean = normalizedEmail(weather.userEmail)
        let entity = CDWeatherCache(context: context)
        entity.id = weather.id
        entity.userEmail = clean
        entity.town = weather.town
        entity.date = weather.date
        entity.highTemp = weather.highTemp.map { NSNumber(value: $0) }
        entity.lowTemp = weather.lowTemp.map { NSNumber(value: $0) }
        entity.humidity = weather.humidity
        entity.condition = weather.condition
        entity.precipProb = weather.precipProb.map { NSNumber(value: $0) }

        // Prune older weather records beyond 7 per user to prevent unbounded growth
        let req = NSFetchRequest<CDWeatherCache>(entityName: "CDWeatherCache")
        req.predicate = NSPredicate(format: "userEmail ==[c] %@", clean)
        req.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
        if let existing = try? context.fetch(req), existing.count > 7 {
            for old in existing.dropFirst(7) {
                context.delete(old)
            }
        }
        try stack.saveContext()
    }

    // MARK: - Reset All Data

    public func resetAllData() throws {
        let entityNames = ["CDUser", "CDElectricityBill", "CDAppliance", "CDSavingsScenario", "CDPrediction", "CDNotificationItem", "CDWeatherCache"]
        for name in entityNames {
            let fetch = NSFetchRequest<NSManagedObject>(entityName: name)
            if let objects = try? context.fetch(fetch) {
                for obj in objects {
                    context.delete(obj)
                }
            }
        }
        try stack.saveContext()
        notifyChange()
    }

    // MARK: - Mapping Helpers

    private func mapUser(_ e: CDUser) -> UserRecord {
        UserRecord(
            id: e.id,
            firstName: e.firstName,
            lastName: e.lastName,
            email: e.email,
            phone: e.phone,
            province: e.province,
            district: e.district,
            town: e.town,
            occupants: Int(e.occupants),
            passwordHash: e.passwordHash
        )
    }

    private func mapBill(_ e: CDElectricityBill) -> BillRecord {
        BillRecord(
            id: e.id,
            userEmail: e.userEmail,
            billingMonth: e.billingMonth,
            totalKWh: e.consumptionKwh,
            totalAmount: e.totalAmount,
            dueDate: e.dueDate,
            providerName: e.providerName,
            scannedDate: e.scannedDate,
            periodStart: e.periodStart,
            periodEnd: e.periodEnd,
            accountNumber: e.accountNumber,
            customerName: e.customerName,
            tariffCategory: e.tariffCategory,
            previousBalance: e.previousBalance,
            payments: e.payments,
            outstandingBalance: e.outstandingBalance,
            outstandingDate: e.outstandingDate,
            readingDate: e.readingDate,
            readingReference: e.readingReference,
            previousReading: e.previousReading?.intValue,
            currentReading: e.currentReading?.intValue,
            electricityCharge: e.electricityCharge,
            sscLevy: e.sscLevy,
            monthlyBill: e.monthlyBill,
            billURL: e.billURL,
            formatTypeRaw: e.formatTypeRaw,
            currency: e.currency,
            rawOCRText: e.rawOCRText,
            extractionConfidence: e.extractionConfidence,
            imageData: e.imageData,
            isVerified: e.isVerified,
            hasPreviousBalanceValue: e.hasPreviousBalanceValue,
            hasPaymentsValue: e.hasPaymentsValue,
            hasOutstandingValue: e.hasOutstandingValue,
            hasReadingsValue: e.hasReadingsValue,
            hasEnergyChargeValue: e.hasEnergyChargeValue,
            hasLevyValue: e.hasLevyValue,
            hasMonthlyBillValue: e.hasMonthlyBillValue
        )
    }

    private func mapAppliance(_ e: CDAppliance) -> ApplianceRecord {
        ApplianceRecord(
            id: e.id,
            userEmail: e.userEmail,
            name: e.name,
            brand: e.brand,
            category: e.category,
            powerW: Int(e.powerW),
            quantity: Int(e.quantity),
            hoursPerDay: e.hoursPerDay,
            usageMode: e.usageMode,
            daysPerWeek: e.daysPerWeek?.intValue
        )
    }

    private func mapScenario(_ e: CDSavingsScenario) -> SavingsScenarioRecord {
        SavingsScenarioRecord(
            id: e.id,
            userEmail: e.userEmail,
            scenarioTitle: e.scenarioTitle,
            applianceName: e.applianceName,
            adjustmentType: e.adjustmentType,
            originalHoursPerDay: e.originalHoursPerDay,
            targetHoursPerDay: e.targetHoursPerDay,
            estimatedKwhSaved: e.estimatedKwhSaved,
            estimatedLkrSaved: e.estimatedLkrSaved,
            createdAt: e.createdAt
        )
    }
}

public enum BillPersistenceError: LocalizedError {
    case contextUnavailable
    case missingRequiredFields(String)
    case saveFailed(String)

    public var errorDescription: String? {
        switch self {
        case .contextUnavailable:
            return "Database storage context is unavailable."
        case .missingRequiredFields(let details):
            return details
        case .saveFailed(let reason):
            return "Failed to save electricity bill: \(reason)"
        }
    }
}
