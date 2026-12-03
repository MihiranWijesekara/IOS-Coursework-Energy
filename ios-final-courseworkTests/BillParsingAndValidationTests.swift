//
//  BillParsingAndValidationTests.swift
//  ios-final-courseworkTests
//
//  Swift Testing suite for Sri Lankan CEB/LECO bill parsing, OCR disambiguation,
//  credit balance handling, and 6-rule Decimal financial validation.
//

import Foundation
import Testing
@testable import ios_final_coursework

@Suite("Bill Parsing & Financial Validation")
struct BillParsingAndValidationTests {
    let parser = ElectricityBillParser()
    let validator = ElectricityBillValidator()

    @Test("Parses complete CEB e-Bill with zero validation warnings")
    func parseCompleteCEBeBill() {
        let sample = """
        Forwarded
        CEB e-Bill
        A/C No: 5410264908 (D1)
        R RANJITH
        B/F: Rs. 2,987.07
        Payments: Rs. 2,200.00
        Outstanding: Rs. 787.07 by 2026-09-17
        Reading Date: 2026-09-30 (457)
        Reading: 10756 - 10678 = 78 Units
        Charge: Rs. 1,588.00
        SSC Levy: Rs. 40.72
        Monthly Bill: Rs. 1,628.72
        Total Due: Rs. 2,415.79
        https://ebill.edl.lk/v1/abc123
        """

        let bill = parser.parse(rawText: sample)
        #expect(bill.formatType == .cebEBill)
        #expect(bill.accountNumber == "5410264908")
        #expect(bill.tariffCode == "D1")
        #expect(bill.customerName == "R RANJITH")
        #expect(bill.previousReading == 10678)
        #expect(bill.currentReading == 10756)
        #expect(bill.consumptionUnits == 78)
        #expect(bill.broughtForward == Decimal(string: "2987.07"))
        #expect(bill.payments == Decimal(string: "2200.00"))
        #expect(bill.outstandingBalance == Decimal(string: "787.07"))
        #expect(bill.energyCharge == Decimal(string: "1588.00"))
        #expect(bill.levyAmount == Decimal(string: "40.72"))
        #expect(bill.monthlyBill == Decimal(string: "1628.72"))
        #expect(bill.totalDue == Decimal(string: "2415.79"))
        #expect(bill.validationWarnings.isEmpty)
    }

    @Test("Detects LECO bill format")
    func detectLECOFormat() {
        let sample = """
        Lanka Electricity Company (LECO)
        Account No: 2208471932
        Total Units: 92 kWh
        Total Due: Rs. 3,450.00
        """
        let bill = parser.parse(rawText: sample)
        #expect(bill.formatType == .lecoBill)
        #expect(bill.provider == "Lanka Electricity Company (LECO)")
        #expect(bill.consumptionUnits == 92)
    }

    @Test("Normalizes OCR character confusions in numeric tokens", arguments: [
        ("1O756", "10756", true),
        ("l245O", "12450", true),
        ("541O2649O8", "5410264908", true),
        ("B7S.00", "875.00", true),
        ("12345", "12345", false)
    ])
    func normalizeNumericTokens(input: String, expected: String, shouldFlagCleaned: Bool) {
        let (cleaned, changed) = parser.normalizeNumericToken(input)
        #expect(cleaned == expected)
        #expect(changed == shouldFlagCleaned)
    }

    @Test("Parses negative and CR credit balances accurately", arguments: [
        ("Outstanding: -Rs. 500.00", Decimal(-500)),
        ("Outstanding: Rs. 500.00 CR", Decimal(-500)),
        ("B/F: Rs. -250.50", Decimal(string: "-250.50")!),
        ("Monthly Bill: Rs. 1,628.72", Decimal(string: "1628.72")!)
    ])
    func parseCreditAndStandardBalances(line: String, expected: Decimal) throws {
        let parsed = try #require(parser.extractDecimalCurrency(from: line))
        #expect(parsed.0 == expected)
    }

    @Test("Flags meter reading discrepancy when current minus previous != consumption")
    func flagMeterDiscrepancy() {
        var bill = ExtractedElectricityBill()
        bill.accountNumber = "1234567890"
        bill.readingDateRaw = "2026-09-30"
        bill.previousReading = 1000
        bill.currentReading = 1100
        bill.consumptionUnits = 85
        bill.totalDue = Decimal(2000)

        let warnings = validator.validate(bill)
        #expect(warnings.contains { $0.title == "Meter Reading Discrepancy" })
    }

    @Test("Flags error when current reading is lower than previous reading")
    func flagInvertedMeterReadings() {
        var bill = ExtractedElectricityBill()
        bill.accountNumber = "1234567890"
        bill.readingDateRaw = "2026-09-30"
        bill.previousReading = 1200
        bill.currentReading = 1100
        bill.consumptionUnits = 100
        bill.totalDue = Decimal(2000)

        let warnings = validator.validate(bill)
        #expect(warnings.contains { $0.severity == .error && $0.title == "Inconsistent Meter Readings" })
    }

    @Test("Flags outstanding balance, monthly bill, and total due discrepancies")
    func flagFinancialDiscrepancies() {
        var bill = ExtractedElectricityBill()
        bill.accountNumber = "1234567890"
        bill.readingDateRaw = "2026-09-30"
        bill.consumptionUnits = 78
        bill.broughtForward = Decimal(1000)
        bill.payments = Decimal(400)
        bill.outstandingBalance = Decimal(700) // expected 600
        bill.energyCharge = Decimal(1500)
        bill.levyAmount = Decimal(50)
        bill.monthlyBill = Decimal(1600) // expected 1550
        bill.totalDue = Decimal(2400)    // expected 2300

        let warnings = validator.validate(bill)
        #expect(warnings.contains { $0.title == "Outstanding Balance Discrepancy" })
        #expect(warnings.contains { $0.title == "Monthly Bill Discrepancy" })
        #expect(warnings.contains { $0.title == "Total Due Discrepancy" })
    }

    @Test("Filters WhatsApp forwarding chrome and timestamps")
    func filterMessagingChrome() {
        let raw = """
        Forwarded
        00:38
        Open this link to view your electricity bill.
        CEB e-Bill
        A/C No: 5410264908 (D1)
        Reading: 100 - 50 = 50 Units
        Monthly Bill: Rs. 1,000.00
        """
        let bill = parser.parse(rawText: raw)
        #expect(bill.accountNumber == "5410264908")
        #expect(bill.consumptionUnits == 50)
    }

    @Test("Groups multi-column Vision bounding boxes top-to-bottom and left-to-right")
    func groupVisionBoundingBoxes() {
        let leftTop = RecognizedTextLine(text: "Monthly Bill:", confidence: 0.95, boundingBox: CGRect(x: 0.1, y: 0.80, width: 0.3, height: 0.02))
        let rightTop = RecognizedTextLine(text: "Rs. 1,628.72", confidence: 0.96, boundingBox: CGRect(x: 0.6, y: 0.805, width: 0.25, height: 0.02))
        let bottom = RecognizedTextLine(text: "Total Due: Rs. 2,415.79", confidence: 0.94, boundingBox: CGRect(x: 0.1, y: 0.40, width: 0.6, height: 0.02))

        let ordered = ElectricityBillOCRService.groupAndOrderLines([bottom, rightTop, leftTop])
        #expect(ordered.count == 2)
        #expect(ordered[0].text == "Monthly Bill: Rs. 1,628.72")
        #expect(ordered[1].text == "Total Due: Rs. 2,415.79")
    }
}
