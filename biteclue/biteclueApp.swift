//
//  biteclueApp.swift
//  biteclue
//
//  Created by Jasmine Hart on 8/9/26.
//

import SwiftUI
import SwiftData

@main
struct biteclueApp: App {
    let modelContainer: ModelContainer

    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    init() {
        let schema = Schema([Food.self, FoodLog.self, Symptom.self, SymptomLog.self, KnownSensitivity.self, DietPreference.self])
        let configuration = ModelConfiguration(schema: schema)
        do {
            modelContainer = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Failed to create SwiftData ModelContainer: \(error)")
        }

        let context = ModelContext(modelContainer)
        PersistenceService(modelContext: context).seedDefaultSymptomsIfNeeded()
    }

    var body: some Scene {
        WindowGroup {
            if hasCompletedOnboarding {
                RootTabView()
            } else {
                OnboardingView(onFinish: { hasCompletedOnboarding = true })
            }
        }
        .modelContainer(modelContainer)
    }
}
