//
//  CustomSymptomsView.swift
//  biteclue
//

import SwiftUI
import SwiftData

struct CustomSymptomsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Symptom.name) private var allSymptoms: [Symptom]
    @State private var showingAdd = false
    @State private var newSymptomName = ""
    @State private var errorMessage: String?

    private var customSymptoms: [Symptom] {
        allSymptoms.filter(\.isCustom)
    }

    private var defaultSymptoms: [Symptom] {
        allSymptoms.filter { !$0.isCustom }
    }

    var body: some View {
        List {
            Section {
                if customSymptoms.isEmpty {
                    Text("You haven't added any custom symptoms yet.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(customSymptoms) { symptom in
                        Label(symptom.name, systemImage: symptom.iconName)
                    }
                    .onDelete(perform: deleteCustomSymptoms)
                }
            } header: {
                Text("Your Custom Symptoms")
            } footer: {
                Text("Swipe to remove a custom symptom. Built-in symptoms can't be removed.")
            }

            Section("Built-in Symptoms") {
                ForEach(defaultSymptoms) { symptom in
                    Label(symptom.name, systemImage: symptom.iconName)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Custom Symptoms")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAdd = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .alert("Add Custom Symptom", isPresented: $showingAdd) {
            TextField("Symptom name", text: $newSymptomName)
            Button("Cancel", role: .cancel) { newSymptomName = "" }
            Button("Add") {
                addSymptom()
            }
        }
    }

    private func addSymptom() {
        let trimmed = newSymptomName.trimmingCharacters(in: .whitespacesAndNewlines)
        newSymptomName = ""
        guard !trimmed.isEmpty else { return }
        let persistence = PersistenceService(modelContext: modelContext)
        do {
            try persistence.createCustomSymptom(name: trimmed)
        } catch {
            errorMessage = "Couldn't add that symptom."
        }
    }

    private func deleteCustomSymptoms(at offsets: IndexSet) {
        let persistence = PersistenceService(modelContext: modelContext)
        for index in offsets {
            try? persistence.deleteSymptom(customSymptoms[index])
        }
    }
}

#Preview {
    NavigationStack { CustomSymptomsView() }
        .modelContainer(for: [Food.self, FoodLog.self, Symptom.self, SymptomLog.self, KnownSensitivity.self, DietPreference.self], inMemory: true)
}
