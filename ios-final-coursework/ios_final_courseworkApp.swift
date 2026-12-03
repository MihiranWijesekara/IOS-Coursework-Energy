//
//  ios_final_courseworkApp.swift
//  ios-final-coursework
//
//  Created by student5 on 2026-10-16.
//

import SwiftUI
import CoreData

@main
struct ios_final_courseworkApp: App {
    private let coreDataStack = CoreDataStack.shared

    init() {
        NotificationManager.shared.configure()
        NotificationManager.shared.requestAuthorization()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, coreDataStack.viewContext)
        }
    }
}
