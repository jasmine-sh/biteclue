//
//  DietPreferencesView.swift
//  biteclue
//
//  Lets the user mark which diets they're trying to follow, so scanned or
//  searched products can be checked against them. The keyword rules behind
//  each diet are a general starting point (see `DietType`), not a
//  certified or medical list — that limitation is called out here and
//  wherever a fit result is shown.
//

import SwiftUI
import SwiftData

struct DietPreferencesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var selections: [DietPreference]
    @State private var errorMessage: String?

    private var selectedTypes: Set<DietType> {
        Set(selections.map(\.dietType))
    }

    var body: some View {
        List {
            Section {
                ForEach(DietType.allCases) { dietType in
                    Toggle(isOn: binding(for: dietType)) {
                        Label(dietType.rawValue, systemImage: dietType.iconName)
                    }
                }
            } footer: {
                Text("When you scan or search a food, BiteClue will check its ingredients against the diets you turn on here and let you know if it appears to fit. These are general starting rules, not certified or medical ingredient lists — always check the full label yourself.")
            }

            if let errorMessage {
                Section {
                    Text(errorMessage).foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Dietary Preferences")
    }

    private func binding(for dietType: DietType) -> Binding<Bool> {
        Binding(
            get: { selectedTypes.contains(dietType) },
            set: { isOn in
                let persistence = PersistenceService(modelContext: modelContext)
                do {
                    try persistence.setDiet(dietType, selected: isOn)
                } catch {
                    errorMessage = "Couldn't update that preference. Please try again."
                }
            }
        )
    }
}

#Preview {
    NavigationStack { DietPreferencesView() }
        .modelContainer(for: [Food.self, FoodLog.self, Symptom.self, SymptomLog.self, KnownSensitivity.self, DietPreference.self], inMemory: true)
}
