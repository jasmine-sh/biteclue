//
//  LogFoodDetailsSheet.swift
//  biteclue
//
//  Small confirmation sheet used whenever a food (from search, scan, or an
//  already-known product) is about to be logged. Kept fast: defaults are
//  pre-filled so most users only need to tap "Log It".
//

import SwiftUI

struct LogFoodDetailsSheet: View {
    @Environment(\.dismiss) private var dismiss

    let foodName: String
    let onSave: (Date, String?, String?) -> Void

    @State private var dateEaten = Date()
    @State private var servingAmount: String
    @State private var notes = ""

    init(foodName: String, defaultServing: String? = nil, onSave: @escaping (Date, String?, String?) -> Void) {
        self.foodName = foodName
        self.onSave = onSave
        _servingAmount = State(initialValue: defaultServing ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("When") {
                    DatePicker("Time eaten", selection: $dateEaten)
                }
                Section("Serving (optional)") {
                    TextField("e.g. 1 cup", text: $servingAmount)
                }
                Section("Notes (optional)") {
                    TextField("Anything else worth remembering", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle(foodName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Log It") {
                        onSave(
                            dateEaten,
                            servingAmount.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : servingAmount,
                            notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : notes
                        )
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
