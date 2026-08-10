//
//  LogFoodHubView.swift
//  biteclue
//
//  Entry point for the "Log" tab and for the Home screen's quick actions.
//

import SwiftUI
import SwiftData

struct LogFoodHubView: View {
    var body: some View {
        List {
            Section {
                NavigationLink(destination: FoodSearchView()) {
                    Label("Search by Name", systemImage: "magnifyingglass")
                }
                NavigationLink(destination: BarcodeScannerFlowView()) {
                    Label("Scan Barcode", systemImage: "barcode.viewfinder")
                }
                NavigationLink(destination: ManualFoodEntryView()) {
                    Label("Enter Manually", systemImage: "square.and.pencil")
                }
            } header: {
                Text("Log a Food")
            }

            Section {
                NavigationLink(destination: SymptomLogView()) {
                    Label("Log Symptoms", systemImage: "heart.text.square")
                }
            } header: {
                Text("Log Symptoms")
            }
        }
        .navigationTitle("Log")
    }
}

#Preview {
    NavigationStack { LogFoodHubView() }
        .modelContainer(for: [Food.self, FoodLog.self, Symptom.self, SymptomLog.self, KnownSensitivity.self, DietPreference.self], inMemory: true)
}
