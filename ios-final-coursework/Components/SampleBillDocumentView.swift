//
//  SampleBillDocumentView.swift
//  ios-final-coursework
//
//  Renders realistic Sri Lankan CEB e-Bills & LECO invoices that can be
//  rasterized via SwiftUI ImageRenderer for genuine Vision OCR on Simulator.
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

public enum SampleSriLankanBillPreset: String, CaseIterable, Identifiable {
    case julyCEB = "Jul 2026 · CEB (64 kWh)"
    case augustCEB = "Aug 2026 · CEB (95 kWh)"
    case septemberLECO = "Sep 2026 · LECO (78 kWh)"

    public var id: String { rawValue }

    var providerHeader: String {
        switch self {
        case .julyCEB, .augustCEB: return "CEB e-Bill Statement"
        case .septemberLECO: return "Lanka Electricity Company (LECO)"
        }
    }

    var accountNumber: String {
        switch self {
        case .julyCEB, .augustCEB: return "5410264908"
        case .septemberLECO: return "2208471932"
        }
    }

    var tariff: String { "D1" }
    var customerName: String { "Achintha Mihiran" }

    var readingDate: String {
        switch self {
        case .julyCEB: return "2026-07-30"
        case .augustCEB: return "2026-08-30"
        case .septemberLECO: return "2026-09-30"
        }
    }

    var prevReading: Int {
        switch self {
        case .julyCEB: return 10519
        case .augustCEB: return 10583
        case .septemberLECO: return 10678
        }
    }

    var currReading: Int {
        switch self {
        case .julyCEB: return 10583
        case .augustCEB: return 10678
        case .septemberLECO: return 10756
        }
    }

    var units: Int { currReading - prevReading }

    var broughtForward: String {
        switch self {
        case .julyCEB: return "1,500.00"
        case .augustCEB: return "1,950.00"
        case .septemberLECO: return "2,987.07"
        }
    }

    var payments: String {
        switch self {
        case .julyCEB: return "1,500.00"
        case .augustCEB: return "1,950.00"
        case .septemberLECO: return "2,200.00"
        }
    }

    var outstanding: String {
        switch self {
        case .julyCEB: return "0.00"
        case .augustCEB: return "0.00"
        case .septemberLECO: return "787.07"
        }
    }

    var energyCharge: String {
        switch self {
        case .julyCEB: return "1,460.00"
        case .augustCEB: return "2,980.00"
        case .septemberLECO: return "1,588.00"
        }
    }

    var sscLevy: String {
        switch self {
        case .julyCEB: return "36.50"
        case .augustCEB: return "74.50"
        case .septemberLECO: return "40.72"
        }
    }

    var monthlyBill: String {
        switch self {
        case .julyCEB: return "1,496.50"
        case .augustCEB: return "3,054.50"
        case .septemberLECO: return "1,628.72"
        }
    }

    var totalDue: String {
        switch self {
        case .julyCEB: return "1,496.50"
        case .augustCEB: return "3,054.50"
        case .septemberLECO: return "2,415.79"
        }
    }
}

public struct SampleBillDocumentView: View {
    public var preset: SampleSriLankanBillPreset

    public init(preset: SampleSriLankanBillPreset = .septemberLECO) {
        self.preset = preset
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(preset.providerHeader)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(Color(red: 0.08, green: 0.20, blue: 0.25))

            Divider().background(Color.gray.opacity(0.35))

            Group {
                Text("A/C No: \(preset.accountNumber) (\(preset.tariff))")
                    .font(.system(size: 13, weight: .semibold))
                Text(preset.customerName)
                    .font(.system(size: 13, weight: .medium))
                Text("B/F: Rs. \(preset.broughtForward)")
                Text("Payments: Rs. \(preset.payments)")
                Text("Outstanding: Rs. \(preset.outstanding) by \(preset.readingDate)")
                Text("Reading Date: \(preset.readingDate) (457)")
                Text("Reading: \(preset.currReading) - \(preset.prevReading) = \(preset.units) Units")
                    .font(.system(size: 13, weight: .semibold))
                Text("Charge: Rs. \(preset.energyCharge)")
                Text("SSC Levy: Rs. \(preset.sscLevy)")
                Text("Monthly Bill: Rs. \(preset.monthlyBill)")
                Text("Total Due: Rs. \(preset.totalDue)")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(Color(red: 0.09, green: 0.45, blue: 0.25))
            }
            .font(.system(size: 13, design: .monospaced))
            .foregroundColor(Color.black.opacity(0.88))

            Divider().background(Color.gray.opacity(0.25))

            Text("https://ebill.edl.lk/v1/sample-\(preset.accountNumber)")
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(.blue)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.28), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.06), radius: 5, x: 0, y: 2)
    }

    #if canImport(UIKit)
    /// Rasterizes this sample bill at high DPI (3x) for genuine Vision OCR (`VNRecognizeTextRequest`).
    @MainActor
    public static func renderHighDPIImage(preset: SampleSriLankanBillPreset = .septemberLECO) -> UIImage? {
        let view = SampleBillDocumentView(preset: preset)
            .frame(width: 420)
            .padding(24)
            .background(Color.white)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3.0
        return renderer.uiImage
    }
    #endif
}
