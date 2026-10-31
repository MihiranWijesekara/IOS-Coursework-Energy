import Foundation
import SwiftData

public final class SwiftDataApplianceService {
    public static let shared = SwiftDataApplianceService()

    private init() {}

    public func createAppliance(
        context: ModelContext,
        name: String,
        brand: String? = nil,
        category: String? = nil,
        userEmail: String = "",
        powerW: Int,
        quantity: Int = 1,
        hoursPerDay: Double,
        usageMode: String = "All day",
        daysPerWeek: Int? = nil,
        user: User? = nil
    ) throws -> Appliance {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw NSError(domain: "ApplianceValidation", code: 1, userInfo: [NSLocalizedDescriptionKey: "Appliance name is required."])
        }

        let normalizedMode = usageMode == "Weekly" ? "Weekly" : "All day"
        let normalizedDays: Int? = normalizedMode == "Weekly" ? max(1, min(7, daysPerWeek ?? 1)) : nil

        let appliance = Appliance(
            name: trimmedName,
            brand: brand?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true ? nil : brand,
            category: category?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true ? nil : category,
            userEmail: user?.email ?? userEmail,
            powerW: powerW,
            quantity: max(1, quantity),
            hoursPerDay: hoursPerDay,
            usageMode: normalizedMode,
            daysPerWeek: normalizedDays,
            user: user
        )

        appliance.user = user
        appliance.userEmail = user?.email ?? userEmail

        context.insert(appliance)
        try context.save()
        print("Saved appliance: \(appliance.name)")
        return appliance
    }

    public func fetchAppliances(context: ModelContext) throws -> [Appliance] {
        let descriptor = FetchDescriptor<Appliance>(sortBy: [SortDescriptor(\.name)])
        return try context.fetch(descriptor)
    }

    public func fetchApplianceById(context: ModelContext, id: UUID) throws -> Appliance? {
        let predicate = #Predicate<Appliance> { appliance in
            appliance.id == id
        }
        let descriptor = FetchDescriptor<Appliance>(predicate: predicate)
        return try context.fetch(descriptor).first
    }

    public func updateAppliance(
        context: ModelContext,
        appliance: Appliance,
        name: String,
        brand: String? = nil,
        category: String? = nil,
        powerW: Int,
        quantity: Int = 1,
        hoursPerDay: Double,
        usageMode: String = "All day",
        daysPerWeek: Int? = nil
    ) throws {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw NSError(domain: "ApplianceValidation", code: 1, userInfo: [NSLocalizedDescriptionKey: "Appliance name is required."])
        }

        appliance.name = trimmedName
        appliance.brand = brand?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true ? nil : brand
        appliance.category = category?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true ? nil : category
        appliance.powerW = powerW
        appliance.quantity = max(1, quantity)
        appliance.hoursPerDay = hoursPerDay
        appliance.usageMode = usageMode == "Weekly" ? "Weekly" : "All day"
        appliance.daysPerWeek = appliance.usageMode == "Weekly" ? max(1, min(7, daysPerWeek ?? 1)) : nil

        try context.save()
    }

    public func deleteAppliance(context: ModelContext, appliance: Appliance) throws {
        context.delete(appliance)
        try context.save()
    }

    public func deleteAppliance(_ appliance: Appliance, in context: ModelContext) throws {
        try deleteAppliance(context: context, appliance: appliance)
    }

    public func appliances(for email: String, in allAppliances: [Appliance]) -> [Appliance] {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else {
            return allAppliances.filter { $0.userEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && $0.user == nil }
        }

        return allAppliances.filter { appliance in
            let byUserEmail = appliance.userEmail.lowercased() == trimmed
            let byRelationEmail = (appliance.user?.email.lowercased() == trimmed)
            return byUserEmail || byRelationEmail
        }
    }
}
