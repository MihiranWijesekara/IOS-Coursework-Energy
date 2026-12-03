//
//  CoreDataStack.swift
//  ios-final-coursework
//
//  Genuine Core Data stack wrapping NSPersistentContainer with support for
//  both on-disk SQLite storage and isolated /dev/null in-memory unit testing.
//

import Foundation
import CoreData

// MARK: - NSManagedObject Subclasses

@objc(CDUser)
public final class CDUser: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var firstName: String
    @NSManaged public var lastName: String
    @NSManaged public var email: String
    @NSManaged public var phone: String?
    @NSManaged public var province: String?
    @NSManaged public var district: String?
    @NSManaged public var town: String?
    @NSManaged public var occupants: Int64
    @NSManaged public var passwordHash: String
}

@objc(CDElectricityBill)
public final class CDElectricityBill: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var userEmail: String
    @NSManaged public var billingMonth: String
    @NSManaged public var totalAmount: Double
    @NSManaged public var consumptionKwh: Double
    @NSManaged public var dueDate: String
    @NSManaged public var providerName: String
    @NSManaged public var scannedDate: Date
    @NSManaged public var periodStart: Date
    @NSManaged public var periodEnd: Date
    @NSManaged public var accountNumber: String
    @NSManaged public var customerName: String
    @NSManaged public var tariffCategory: String
    @NSManaged public var previousBalance: Double
    @NSManaged public var payments: Double
    @NSManaged public var outstandingBalance: Double
    @NSManaged public var outstandingDate: String
    @NSManaged public var readingDate: String
    @NSManaged public var readingReference: String
    @NSManaged public var previousReading: NSNumber?
    @NSManaged public var currentReading: NSNumber?
    @NSManaged public var electricityCharge: Double
    @NSManaged public var sscLevy: Double
    @NSManaged public var monthlyBill: Double
    @NSManaged public var billURL: String
    @NSManaged public var formatTypeRaw: String
    @NSManaged public var currency: String
    @NSManaged public var rawOCRText: String
    @NSManaged public var extractionConfidence: Double
    @NSManaged public var imageData: Data?
    @NSManaged public var isVerified: Bool
    @NSManaged public var hasPreviousBalanceValue: Bool
    @NSManaged public var hasPaymentsValue: Bool
    @NSManaged public var hasOutstandingValue: Bool
    @NSManaged public var hasReadingsValue: Bool
    @NSManaged public var hasEnergyChargeValue: Bool
    @NSManaged public var hasLevyValue: Bool
    @NSManaged public var hasMonthlyBillValue: Bool
}

@objc(CDAppliance)
public final class CDAppliance: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var userEmail: String
    @NSManaged public var name: String
    @NSManaged public var brand: String?
    @NSManaged public var category: String?
    @NSManaged public var powerW: Int64
    @NSManaged public var quantity: Int64
    @NSManaged public var hoursPerDay: Double
    @NSManaged public var usageMode: String
    @NSManaged public var daysPerWeek: NSNumber?
}

@objc(CDSavingsScenario)
public final class CDSavingsScenario: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var userEmail: String
    @NSManaged public var scenarioTitle: String
    @NSManaged public var applianceName: String
    @NSManaged public var adjustmentType: String
    @NSManaged public var originalHoursPerDay: Double
    @NSManaged public var targetHoursPerDay: Double
    @NSManaged public var estimatedKwhSaved: Double
    @NSManaged public var estimatedLkrSaved: Double
    @NSManaged public var createdAt: Date
}

@objc(CDPrediction)
public final class CDPrediction: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var userEmail: String
    @NSManaged public var predictedKwh: Double
    @NSManaged public var predictedBill: Double
    @NSManaged public var predictionDate: Date
    @NSManaged public var usedCoreML: Bool
}

@objc(CDNotificationItem)
public final class CDNotificationItem: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var userEmail: String
    @NSManaged public var title: String
    @NSManaged public var message: String
    @NSManaged public var category: String
    @NSManaged public var isRead: Bool
    @NSManaged public var createdAt: Date
}

@objc(CDWeatherCache)
public final class CDWeatherCache: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var userEmail: String
    @NSManaged public var town: String
    @NSManaged public var date: Date
    @NSManaged public var highTemp: NSNumber?
    @NSManaged public var lowTemp: NSNumber?
    @NSManaged public var humidity: Double
    @NSManaged public var condition: String?
    @NSManaged public var precipProb: NSNumber?
}

// MARK: - Core Data Stack

public final class CoreDataStack: @unchecked Sendable {
    public static let shared = CoreDataStack(inMemory: false)

    public let container: NSPersistentContainer

    public var viewContext: NSManagedObjectContext {
        container.viewContext
    }

    public init(inMemory: Bool = false) {
        let model = Self.buildManagedObjectModel()
        container = NSPersistentContainer(name: "EnergyLens", managedObjectModel: model)

        if inMemory {
            let description = NSPersistentStoreDescription()
            description.url = URL(fileURLWithPath: "/dev/null")
            description.shouldAddStoreAsynchronously = false
            container.persistentStoreDescriptions = [description]
        } else if let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            try? FileManager.default.createDirectory(at: appSupport, withIntermediateDirectories: true)
            let storeURL = appSupport.appendingPathComponent("EnergyLens.sqlite")
            let description = NSPersistentStoreDescription(url: storeURL)
            description.shouldMigrateStoreAutomatically = true
            description.shouldInferMappingModelAutomatically = true
            container.persistentStoreDescriptions = [description]
        }

        container.loadPersistentStores { _, error in
            if let error {
                assertionFailure("Core Data store failed to load: \(error.localizedDescription)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    public func saveContext() throws {
        let context = container.viewContext
        if context.hasChanges {
            try context.save()
        }
    }

    // MARK: - Programmatic Model Builder (mirrors EnergyLens.xcdatamodeld)

    public static func buildManagedObjectModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()

        func attr(_ name: String, _ type: NSAttributeType, optional: Bool = false, defaultValue: Any? = nil, external: Bool = false) -> NSAttributeDescription {
            let desc = NSAttributeDescription()
            desc.name = name
            desc.attributeType = type
            desc.isOptional = optional
            desc.defaultValue = defaultValue
            desc.allowsExternalBinaryDataStorage = external
            return desc
        }

        // CDUser
        let userEntity = NSEntityDescription()
        userEntity.name = "CDUser"
        userEntity.managedObjectClassName = NSStringFromClass(CDUser.self)
        userEntity.properties = [
            attr("id", .UUIDAttributeType),
            attr("firstName", .stringAttributeType, defaultValue: ""),
            attr("lastName", .stringAttributeType, defaultValue: ""),
            attr("email", .stringAttributeType, defaultValue: ""),
            attr("phone", .stringAttributeType, optional: true),
            attr("province", .stringAttributeType, optional: true),
            attr("district", .stringAttributeType, optional: true),
            attr("town", .stringAttributeType, optional: true),
            attr("occupants", .integer64AttributeType, defaultValue: Int64(3)),
            attr("passwordHash", .stringAttributeType, defaultValue: "")
        ]

        // CDElectricityBill
        let billEntity = NSEntityDescription()
        billEntity.name = "CDElectricityBill"
        billEntity.managedObjectClassName = NSStringFromClass(CDElectricityBill.self)
        billEntity.properties = [
            attr("id", .UUIDAttributeType),
            attr("userEmail", .stringAttributeType, defaultValue: ""),
            attr("billingMonth", .stringAttributeType, defaultValue: ""),
            attr("totalAmount", .doubleAttributeType, defaultValue: 0.0),
            attr("consumptionKwh", .doubleAttributeType, defaultValue: 0.0),
            attr("dueDate", .stringAttributeType, defaultValue: ""),
            attr("providerName", .stringAttributeType, defaultValue: "CEB"),
            attr("scannedDate", .dateAttributeType),
            attr("periodStart", .dateAttributeType),
            attr("periodEnd", .dateAttributeType),
            attr("accountNumber", .stringAttributeType, defaultValue: ""),
            attr("customerName", .stringAttributeType, defaultValue: ""),
            attr("tariffCategory", .stringAttributeType, defaultValue: ""),
            attr("previousBalance", .doubleAttributeType, defaultValue: 0.0),
            attr("payments", .doubleAttributeType, defaultValue: 0.0),
            attr("outstandingBalance", .doubleAttributeType, defaultValue: 0.0),
            attr("outstandingDate", .stringAttributeType, defaultValue: ""),
            attr("readingDate", .stringAttributeType, defaultValue: ""),
            attr("readingReference", .stringAttributeType, defaultValue: ""),
            attr("previousReading", .integer64AttributeType, optional: true),
            attr("currentReading", .integer64AttributeType, optional: true),
            attr("electricityCharge", .doubleAttributeType, defaultValue: 0.0),
            attr("sscLevy", .doubleAttributeType, defaultValue: 0.0),
            attr("monthlyBill", .doubleAttributeType, defaultValue: 0.0),
            attr("billURL", .stringAttributeType, defaultValue: ""),
            attr("formatTypeRaw", .stringAttributeType, defaultValue: "Standard Bill"),
            attr("currency", .stringAttributeType, defaultValue: "LKR"),
            attr("rawOCRText", .stringAttributeType, defaultValue: ""),
            attr("extractionConfidence", .doubleAttributeType, defaultValue: 1.0),
            attr("imageData", .binaryDataAttributeType, optional: true, external: true),
            attr("isVerified", .booleanAttributeType, defaultValue: true),
            attr("hasPreviousBalanceValue", .booleanAttributeType, defaultValue: false),
            attr("hasPaymentsValue", .booleanAttributeType, defaultValue: false),
            attr("hasOutstandingValue", .booleanAttributeType, defaultValue: false),
            attr("hasReadingsValue", .booleanAttributeType, defaultValue: false),
            attr("hasEnergyChargeValue", .booleanAttributeType, defaultValue: false),
            attr("hasLevyValue", .booleanAttributeType, defaultValue: false),
            attr("hasMonthlyBillValue", .booleanAttributeType, defaultValue: false)
        ]

        // CDAppliance
        let applianceEntity = NSEntityDescription()
        applianceEntity.name = "CDAppliance"
        applianceEntity.managedObjectClassName = NSStringFromClass(CDAppliance.self)
        applianceEntity.properties = [
            attr("id", .UUIDAttributeType),
            attr("userEmail", .stringAttributeType, defaultValue: ""),
            attr("name", .stringAttributeType, defaultValue: ""),
            attr("brand", .stringAttributeType, optional: true),
            attr("category", .stringAttributeType, optional: true),
            attr("powerW", .integer64AttributeType, defaultValue: Int64(0)),
            attr("quantity", .integer64AttributeType, defaultValue: Int64(1)),
            attr("hoursPerDay", .doubleAttributeType, defaultValue: 0.0),
            attr("usageMode", .stringAttributeType, defaultValue: "All day"),
            attr("daysPerWeek", .integer64AttributeType, optional: true)
        ]

        // CDSavingsScenario
        let scenarioEntity = NSEntityDescription()
        scenarioEntity.name = "CDSavingsScenario"
        scenarioEntity.managedObjectClassName = NSStringFromClass(CDSavingsScenario.self)
        scenarioEntity.properties = [
            attr("id", .UUIDAttributeType),
            attr("userEmail", .stringAttributeType, defaultValue: ""),
            attr("scenarioTitle", .stringAttributeType, defaultValue: ""),
            attr("applianceName", .stringAttributeType, defaultValue: ""),
            attr("adjustmentType", .stringAttributeType, defaultValue: ""),
            attr("originalHoursPerDay", .doubleAttributeType, defaultValue: 0.0),
            attr("targetHoursPerDay", .doubleAttributeType, defaultValue: 0.0),
            attr("estimatedKwhSaved", .doubleAttributeType, defaultValue: 0.0),
            attr("estimatedLkrSaved", .doubleAttributeType, defaultValue: 0.0),
            attr("createdAt", .dateAttributeType)
        ]

        // CDPrediction
        let predictionEntity = NSEntityDescription()
        predictionEntity.name = "CDPrediction"
        predictionEntity.managedObjectClassName = NSStringFromClass(CDPrediction.self)
        predictionEntity.properties = [
            attr("id", .UUIDAttributeType),
            attr("userEmail", .stringAttributeType, defaultValue: ""),
            attr("predictedKwh", .doubleAttributeType, defaultValue: 0.0),
            attr("predictedBill", .doubleAttributeType, defaultValue: 0.0),
            attr("predictionDate", .dateAttributeType),
            attr("usedCoreML", .booleanAttributeType, defaultValue: true)
        ]

        // CDNotificationItem
        let notificationEntity = NSEntityDescription()
        notificationEntity.name = "CDNotificationItem"
        notificationEntity.managedObjectClassName = NSStringFromClass(CDNotificationItem.self)
        notificationEntity.properties = [
            attr("id", .UUIDAttributeType),
            attr("userEmail", .stringAttributeType, defaultValue: ""),
            attr("title", .stringAttributeType, defaultValue: ""),
            attr("message", .stringAttributeType, defaultValue: ""),
            attr("category", .stringAttributeType, defaultValue: "general"),
            attr("isRead", .booleanAttributeType, defaultValue: false),
            attr("createdAt", .dateAttributeType)
        ]

        // CDWeatherCache
        let weatherEntity = NSEntityDescription()
        weatherEntity.name = "CDWeatherCache"
        weatherEntity.managedObjectClassName = NSStringFromClass(CDWeatherCache.self)
        weatherEntity.properties = [
            attr("id", .UUIDAttributeType),
            attr("userEmail", .stringAttributeType, defaultValue: ""),
            attr("town", .stringAttributeType, defaultValue: "Colombo"),
            attr("date", .dateAttributeType),
            attr("highTemp", .doubleAttributeType, optional: true),
            attr("lowTemp", .doubleAttributeType, optional: true),
            attr("humidity", .doubleAttributeType, defaultValue: 75.0),
            attr("condition", .stringAttributeType, optional: true),
            attr("precipProb", .doubleAttributeType, optional: true)
        ]

        model.entities = [
            userEntity,
            billEntity,
            applianceEntity,
            scenarioEntity,
            predictionEntity,
            notificationEntity,
            weatherEntity
        ]
        return model
    }
}
