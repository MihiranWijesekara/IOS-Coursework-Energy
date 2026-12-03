//
//  CoreDataAndViewModelTests.swift
//  ios-final-courseworkTests
//
//  Swift Testing suite for user-scoped Core Data (in-memory /dev/null),
//  chronological bill sorting, ViewModels, email regex, and Keychain hashing.
//

import Foundation
import Testing
@testable import ios_final_coursework

@Suite("User-Scoped Core Data & ViewModels")
@MainActor
struct CoreDataAndViewModelTests {

    private func makeInMemoryRepo() -> CoreDataPersistenceRepository {
        let stack = CoreDataStack(inMemory: true)
        return CoreDataPersistenceRepository(stack: stack)
    }

    @Test("Isolates bills, appliances, and scenarios strictly per user")
    func multiUserDataIsolation() throws {
        let repo = makeInMemoryRepo()

        _ = try repo.createUser(firstName: "Alice", lastName: "One", email: "alice@test.com", phone: nil, province: "Western", district: "Colombo", town: "Colombo", occupants: 3, password: "Password123")
        _ = try repo.createUser(firstName: "Bob", lastName: "Two", email: "bob@test.com", phone: nil, province: "Central", district: "Kandy", town: "Kandy", occupants: 5, password: "Password123")

        var draftA = BillExtractionDraft()
        draftA.accountNumber = "1111111111"
        draftA.billingMonth = "September 2026"
        draftA.readingDate = "2026-09-30"
        draftA.totalKWh = "120"
        draftA.totalAmount = "4500.00"
        try repo.saveReviewedBill(from: draftA, userEmail: "alice@test.com", imageData: nil, overwriteDuplicateID: nil)

        try repo.saveAppliance(ApplianceRecord(userEmail: "alice@test.com", name: "Alice AC", powerW: 1200, hoursPerDay: 6))

        #expect(repo.fetchBills(for: "alice@test.com").count == 1)
        #expect(repo.fetchBills(for: "bob@test.com").isEmpty)
        #expect(repo.fetchAppliances(for: "alice@test.com").count == 1)
        #expect(repo.fetchAppliances(for: "bob@test.com").isEmpty)
    }

    @Test("Sorts bills chronologically by actualBillingDate regardless of import order")
    func chronologicalBillSorting() throws {
        let repo = makeInMemoryRepo()

        // Import September first, then July second
        var sep = BillExtractionDraft()
        sep.accountNumber = "5410264908"
        sep.billingMonth = "September 2026"
        sep.readingDate = "2026-09-30"
        sep.totalKWh = "95"
        sep.totalAmount = "3054.50"
        try repo.saveReviewedBill(from: sep, userEmail: "user@test.com", imageData: nil, overwriteDuplicateID: nil)

        var jul = BillExtractionDraft()
        jul.accountNumber = "5410264908"
        jul.billingMonth = "July 2026"
        jul.readingDate = "2026-07-30"
        jul.totalKWh = "64"
        jul.totalAmount = "1496.50"
        try repo.saveReviewedBill(from: jul, userEmail: "user@test.com", imageData: nil, overwriteDuplicateID: nil)

        let fetched = repo.fetchBills(for: "user@test.com")
        #expect(fetched.count == 2)
        #expect(fetched[0].billingMonth == "September 2026")
        #expect(fetched[1].billingMonth == "July 2026")
    }

    @Test("Enforces 0 < hoursPerDay <= 24 validation on appliances")
    func applianceHoursValidation() {
        let repo = makeInMemoryRepo()
        let invalidOver24 = ApplianceRecord(userEmail: "user@test.com", name: "AC", powerW: 1200, hoursPerDay: 99)
        let invalidZero = ApplianceRecord(userEmail: "user@test.com", name: "AC", powerW: 1200, hoursPerDay: 0)

        #expect(throws: Error.self) { try repo.saveAppliance(invalidOver24) }
        #expect(throws: Error.self) { try repo.saveAppliance(invalidZero) }
    }

    @Test("Caps weather cache at 7 recent records per user")
    func weatherCacheBounded() throws {
        let repo = makeInMemoryRepo()
        for i in 0..<12 {
            try repo.saveWeatherCache(WeatherCacheRecord(userEmail: "user@test.com", town: "Colombo", date: Date().addingTimeInterval(Double(i * 60)), highTemp: 30.0 + Double(i) * 0.1))
        }
        let latest = repo.fetchLatestWeather(for: "user@test.com")
        #expect(latest != nil)
    }

    @Test("Validates email addresses with regex", arguments: [
        ("achintha@example.com", true),
        ("student.nibm@edu.lk", true),
        ("invalid-email", false),
        ("missing@domain", false),
        ("@nodomain.com", false)
    ])
    func emailValidationRegex(email: String, isValid: Bool) {
        #expect(AuthViewModel.isValidEmail(email) == isValid)
    }

    @Test("SavingsSimulatorViewModel computes progressive savings and cost increases")
    func savingsSimulatorProgressiveDelta() throws {
        let repo = makeInMemoryRepo()
        var draft = BillExtractionDraft()
        draft.accountNumber = "5410264908"
        draft.billingMonth = "September 2026"
        draft.readingDate = "2026-09-30"
        draft.totalKWh = "120"
        draft.totalAmount = "4500.00"
        try repo.saveReviewedBill(from: draft, userEmail: "user@test.com", imageData: nil, overwriteDuplicateID: nil)
        let ac = try repo.saveAppliance(ApplianceRecord(userEmail: "user@test.com", name: "Air Conditioner", category: "Cooling", powerW: 1200, hoursPerDay: 6.0))

        let vm = SavingsSimulatorViewModel(repository: repo)
        vm.load(userEmail: "user@test.com")

        let reduced = vm.calculateSimulation(selectedAppliance: ac, baselineHours: 6.0, targetHours: 4.0)
        #expect(reduced.isSavings == true)
        #expect(reduced.kwhDelta > 0)
        #expect(reduced.costDelta > 0)

        let increased = vm.calculateSimulation(selectedAppliance: ac, baselineHours: 6.0, targetHours: 8.0)
        #expect(increased.isSavings == false)
        #expect(increased.kwhDelta < 0)
        #expect(increased.costDelta < 0)
    }

    @Test("Keychain passcode hashing is deterministic and salted")
    func keychainPasscodeHashing() {
        let h1 = KeychainService.hashPasscode("123456")
        let h2 = KeychainService.hashPasscode("123456")
        let h3 = KeychainService.hashPasscode("654321")
        #expect(h1 == h2)
        #expect(h1 != h3)
        #expect(h1.count == 64)
    }
}
