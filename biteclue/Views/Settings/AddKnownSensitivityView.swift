//
//  AddKnownSensitivityView.swift
//  biteclue
//

import SwiftUI
import SwiftData

struct AddKnownSensitivityView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var ingredientName = ""
    @State private var kind: SensitivityKind = .sensitivity
    @State private var notes = ""
    @State private var errorMessage: String?

    private var isValid: Bool {
        !ingredientName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("e.g. Peanuts, Milk, Gluten", text: $ingredientName)
                        .autocorrectionDisabled()
                } header: {
                    Text("Food or Ingredient")
                } footer: {
                    Text("BiteClue will flag this whenever it appears in a scanned or searched product's ingredient list.")
                }

                Section("Type") {
                    Picker("Type", selection: $kind) {
                        ForEach(SensitivityKind.allCases) { kind in
                            Text(kind.rawValue).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Notes (optional)") {
                    TextField("Anything else worth remembering", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Known Sensitivity")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                        .disabled(!isValid)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func save() {
        let persistence = PersistenceService(modelContext: modelContext)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try persistence.createKnownSensitivity(
                ingredientName: ingredientName,
                kind: kind,
                notes: trimmedNotes.isEmpty ? nil : trimmedNotes
            )
            dismiss()
        } catch {
            errorMessage = "Couldn't save this sensitivity. Please try again."
        }
    }
}

#Preview {
    AddKnownSensitivityView()
        .modelContainer(for: [Food.self, FoodLog.self, Symptom.self, SymptomLog.self, KnownSensitivity.self, DietPreference.self], inMemory: true)
}
