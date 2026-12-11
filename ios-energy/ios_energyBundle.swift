//
//  ios_energyBundle.swift
//  ios-energy
//
//  Created by student5 on 2026-10-28.
//

import WidgetKit
import SwiftUI

//@main
//struct ios_energyBundle: WidgetBundle {
//    var body: some Widget {
//        ios_energy()
//        ios_energyControl()
//        ios_energyLiveActivity()
//    }
//}

@main
struct ios_energyBundle: WidgetBundle {
    var body: some Widget {
        EnergyLensWidget()
    }
}
struct EnergyLensEntry: TimelineEntry {
    let date: Date
}

struct EnergyLensProvider: TimelineProvider {
    func placeholder(in context: Context) -> EnergyLensEntry {
        EnergyLensEntry(date: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (EnergyLensEntry) -> Void) {
        completion(EnergyLensEntry(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<EnergyLensEntry>) -> Void) {
        let entry = EnergyLensEntry(date: Date())
        let timeline = Timeline(entries: [entry], policy: .atEnd)
        completion(timeline)
    }
}

struct EnergyLensWidgetEntryView: View {
    var entry: EnergyLensProvider.Entry

    var body: some View {
        ZStack {
            Color(.systemBackground)
            VStack(spacing: 4) {
                Image(systemName: "bolt.fill")
                    .imageScale(.large)
                    .foregroundColor(.yellow)
                Text("Energy Lens")
                    .font(.headline)
                Text(entry.date, style: .time)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
        }
    }
}

struct EnergyLensWidget: Widget {
    let kind: String = "EnergyLensWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: EnergyLensProvider()) { entry in
            EnergyLensWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Energy Lens")
        .description("Shows a quick glance for Energy Lens.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#Preview(as: .systemSmall) {
    EnergyLensWidget()
} timeline: {
    EnergyLensEntry(date: .now)
}

