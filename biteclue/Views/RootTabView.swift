//
//  RootTabView.swift
//  biteclue
//

import SwiftUI
import SwiftData

struct RootTabView: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house.fill") {
                NavigationStack { HomeView() }
            }
            Tab("Log", systemImage: "plus.circle.fill") {
                NavigationStack { LogFoodHubView() }
            }
            Tab("Insights", systemImage: "chart.bar.fill") {
                NavigationStack { InsightsView() }
            }
            Tab("History", systemImage: "clock.fill") {
                NavigationStack { HistoryView() }
            }
            Tab("Settings", systemImage: "gearshape.fill") {
                NavigationStack { SettingsView() }
            }
        }
    }
}

#Preview {
    RootTabView()
        .modelContainer(for: [Food.self, FoodLog.self, Symptom.self, SymptomLog.self, KnownSensitivity.self, DietPreference.self], inMemory: true)
}
