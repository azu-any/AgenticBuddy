//
//  AgenticBuddyApp.swift
//  AgenticBuddy
//
//  Created by Azuany Mila Cerón on 5/13/26.
//

import SwiftUI
import SwiftData

@main
struct AgenticBuddyApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Item.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            BrainDumpInputView()
        }
        .modelContainer(sharedModelContainer)
    }
}
