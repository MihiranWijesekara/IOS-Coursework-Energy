//
//  EnergyLensWidgetExtension.swift
//  EnergyLensWidget
//
//  Dedicated WidgetKit Extension (@main WidgetBundle) supporting
//  .systemSmall, .systemMedium, and .systemLarge plus AppIntents refresh.
//

import WidgetKit
import SwiftUI
import AppIntents

// MARK: - AppIntent for Interactive Widget & Siri Shortcut
public struct RefreshForecastIntent: AppIntent {
    public static let title: LocalizedStringResource = "Refresh EnergyLens Forecast"
    public static let description = IntentDescription("Reloads your latest EnergyLens electricity usage and Core ML forecast.")

    public init() {}

    public func perform() async throws -> some IntentResult {
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

// MARK: - Shared Snapshot Reader
struct ExtensionWidgetSnapshot: Codable, Sendable {
    var billingMonth: String
    var currentKWh: Double
    var currentBillAmount: Double
    var currency: String
    var predictedNextKWh: Double
    var predictedNextCost: Double
    var usedCoreML: Bool
    var town: String
    var temperatureC: Double
    var updatedAt: Date

    static let sample = ExtensionWidgetSnapshot(
        billingMonth: "SEPTEMBER 2026",
        currentKWh: 78.0,
        currentBillAmount: 1628.72,
        currency: "Rs.",
        predictedNextKWh: 115.0,
        predictedNextCost: 2405.0,
        usedCoreML: true,
        town: "Colombo",
        temperatureC: 31.0,
        updatedAt: Date()
    )

    static func load() -> ExtensionWidgetSnapshot {
        let appGroupID = "group.Achintha.ios-final-coursework"
        let key = "energy_lens_widget_snapshot"
        if let defaults = UserDefaults(suiteName: appGroupID),
           let data = defaults.data(forKey: key),
           let decoded = try? JSONDecoder().decode(ExtensionWidgetSnapshot.self, from: data) {
            return decoded
        }
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode(ExtensionWidgetSnapshot.self, from: data) {
            return decoded
        }
        return .sample
    }
}

// MARK: - Timeline Entry & Provider
struct ExtensionEnergyEntry: TimelineEntry {
    let date: Date
    let snapshot: ExtensionWidgetSnapshot
}

struct ExtensionWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> ExtensionEnergyEntry {
        ExtensionEnergyEntry(date: Date(), snapshot: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (ExtensionEnergyEntry) -> Void) {
        completion(ExtensionEnergyEntry(date: Date(), snapshot: ExtensionWidgetSnapshot.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ExtensionEnergyEntry>) -> Void) {
        let entry = ExtensionEnergyEntry(date: Date(), snapshot: ExtensionWidgetSnapshot.load())
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
}

// MARK: - Widget Views
struct ExtensionWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    let entry: ExtensionEnergyEntry

    private var gradientBackground: some View {
        LinearGradient(
            colors: [
                Color(red: 0.05, green: 0.20, blue: 0.16),
                Color(red: 0.12, green: 0.48, blue: 0.30)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var body: some View {
        Group {
            switch family {
            case .systemLarge:
                largeView
            case .systemMedium:
                mediumView
            default:
                smallView
            }
        }
        .containerBackground(for: .widget) {
            gradientBackground
        }
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("THIS MONTH · \(entry.snapshot.billingMonth)")
                .font(.caption2.weight(.bold))
                .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                .lineLimit(1)

            Spacer(minLength: 2)

            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text("\(Int(entry.snapshot.currentKWh))")
                    .font(.system(.title, design: .rounded).weight(.black))
                    .foregroundColor(.white)
                Text("kWh")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.white.opacity(0.9))
            }

            Text("\(entry.snapshot.currency) \(String(format: "%.2f", entry.snapshot.currentBillAmount))")
                .font(.subheadline.weight(.bold))
                .foregroundColor(.white)

            Spacer(minLength: 2)

            HStack(spacing: 4) {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.caption2.weight(.bold))
                    .foregroundColor(Color(red: 0.95, green: 0.85, blue: 0.35))
                Text("Next: \(Int(entry.snapshot.predictedNextKWh)) kWh")
                    .font(.caption2.weight(.bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.white.opacity(0.18))
            .cornerRadius(8)
        }
        .padding(12)
    }

    private var mediumView: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: "bolt.circle.fill")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                    Text("THIS MONTH · \(entry.snapshot.billingMonth)")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                        .lineLimit(1)
                }

                Spacer(minLength: 2)

                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(Int(entry.snapshot.currentKWh))")
                        .font(.system(.largeTitle, design: .rounded).weight(.black))
                        .foregroundColor(.white)
                    Text("kWh")
                        .font(.callout.weight(.semibold))
                        .foregroundColor(.white.opacity(0.92))
                }

                Text("\(entry.snapshot.currency) \(String(format: "%.2f", entry.snapshot.currentBillAmount))")
                    .font(.headline.weight(.bold))
                    .foregroundColor(.white)

                Spacer(minLength: 2)

                Text("Imported bill · \(entry.snapshot.town)")
                    .font(.caption2.weight(.medium))
                    .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(Color(red: 0.95, green: 0.85, blue: 0.35))
                    Text(entry.snapshot.usedCoreML ? "CORE ML" : "FORECAST")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(Color(red: 0.85, green: 0.96, blue: 0.90))
                }

                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(Int(entry.snapshot.predictedNextKWh))")
                        .font(.system(.title2, design: .rounded).weight(.black))
                        .foregroundColor(.white)
                    Text("kWh")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.white.opacity(0.85))
                }

                Text("Est. \(entry.snapshot.currency) \(Int(entry.snapshot.predictedNextCost))")
                    .font(.caption.weight(.bold))
                    .foregroundColor(.white)

                HStack(spacing: 4) {
                    Image(systemName: "thermometer.sun.fill")
                        .font(.caption2)
                    Text("\(Int(entry.snapshot.temperatureC))°C · \(entry.snapshot.town)")
                        .font(.caption2.weight(.medium))
                }
                .foregroundColor(.white.opacity(0.8))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.16))
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.24), lineWidth: 1)
            )
        }
        .padding(14)
    }

    private var largeView: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("ENERGYLENS", systemImage: "bolt.circle.fill")
                    .font(.caption.weight(.bold))
                    .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                Spacer()
                Button(intent: RefreshForecastIntent()) {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption.weight(.bold))
                        .foregroundColor(.white)
                        .padding(6)
                        .background(Color.white.opacity(0.18))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("THIS MONTH · \(entry.snapshot.billingMonth)")
                    .font(.caption2.weight(.bold))
                    .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(Int(entry.snapshot.currentKWh))")
                        .font(.system(size: 44, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Text("kWh")
                        .font(.title3.weight(.semibold))
                        .foregroundColor(.white.opacity(0.9))
                }
                Text("\(entry.snapshot.currency) \(String(format: "%.2f", entry.snapshot.currentBillAmount))")
                    .font(.title3.weight(.bold))
                    .foregroundColor(.white)
            }

            Divider().background(Color.white.opacity(0.25))

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .foregroundColor(Color(red: 0.95, green: 0.85, blue: 0.35))
                    Text("NEXT MONTH · \(entry.snapshot.usedCoreML ? "CORE ML FORECAST" : "FORECAST")")
                        .font(.caption.weight(.bold))
                        .foregroundColor(.white.opacity(0.9))
                }
                HStack {
                    Text("\(Int(entry.snapshot.predictedNextKWh)) kWh")
                        .font(.title2.weight(.black))
                        .foregroundColor(.white)
                    Spacer()
                    Text("Est. \(entry.snapshot.currency) \(Int(entry.snapshot.predictedNextCost))")
                        .font(.headline.weight(.bold))
                        .foregroundColor(Color(red: 0.72, green: 0.92, blue: 0.82))
                }
                Text("\(Int(entry.snapshot.temperatureC))°C in \(entry.snapshot.town) · Updated \(entry.snapshot.updatedAt.formatted(date: .omitted, time: .shortened))")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.75))
            }
            .padding(12)
            .background(Color.white.opacity(0.15))
            .cornerRadius(14)
        }
        .padding(16)
    }
}

// MARK: - Widget & Bundle Entry Point
struct EnergyLensSummaryWidget: Widget {
    let kind: String = "EnergyLensWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ExtensionWidgetProvider()) { entry in
            ExtensionWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("EnergyLens Summary")
        .description("Track current electricity consumption and next month Core ML prediction.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct EnergyLensWidgetBundle: WidgetBundle {
    var body: some Widget {
        EnergyLensSummaryWidget()
    }
}
