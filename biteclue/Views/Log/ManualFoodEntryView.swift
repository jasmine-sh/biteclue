//
//  ManualFoodEntryView.swift
//  biteclue
//
//  Fallback for foods that can't be found by search or barcode.
//

import SwiftUI
import SwiftData

struct ManualFoodEntryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = ManualFoodEntryViewModel()

    var body: some View {
        Form {
            Section("Food") {
                TextField("Name", text: $viewModel.name)
                    .accessibilityLabel("Food name")
                TextField("Brand (optional)", text: $viewModel.brand)
                TextField("Serving size (optional)", text: $viewModel.servingSize)
            }

            Section {
                TextField("e.g. Water, Sugar, Milk, Cocoa", text: $viewModel.ingredientsText, axis: .vertical)
                    .lineLimit(3...6)
            } header: {
                Text("Ingredients (optional)")
            } footer: {
                Text("Separate ingredients with commas, as they'd appear on a label.")
            }

            Section("When did you eat this?") {
                DatePicker("Time eaten", selection: $viewModel.dateEaten)
                    .datePickerStyle(.compact)
            }

            Section("Notes (optional)") {
                TextField("Anything else worth remembering", text: $viewModel.notes, axis: .vertical)
                    .lineLimit(2...4)
            }

            if let errorMessage = viewModel.errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Add Food")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    let persistence = PersistenceService(modelContext: modelContext)
                    if viewModel.save(persistence: persistence) {
                        dismiss()
                    }
                }
                .disabled(!viewModel.isValid)
            }
        }
    }
}

#Preview {
    NavigationStack { ManualFoodEntryView() }
        .modelContainer(for: [Food.self, FoodLog.self, Symptom.self, SymptomLog.self, KnownSensitivity.self, DietPreference.self], inMemory: true)
}
