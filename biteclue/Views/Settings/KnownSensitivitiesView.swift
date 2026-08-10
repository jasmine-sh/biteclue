//
//  KnownSensitivitiesView.swift
//  biteclue
//
//  Lets the user tell BiteClue about foods/ingredients they already know
//  they're sensitive to (a diagnosed allergy, intolerance, or anything else
//  they're already aware of). This is separate from the app's inferred
//  "possible association" analysis — it's a fact the user is stating
//  themselves, so it's surfaced with direct language everywhere ingredients
//  are shown, rather than hedged like the statistical associations.
//

import SwiftUI
import SwiftData

struct KnownSensitivitiesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \KnownSensitivity.ingredientName) private var sensitivities: [KnownSensitivity]
    @State private var showingAdd = false

    var body: some View {
        Group {
            if sensitivities.isEmpty {
                EmptyStateView(
                    systemImage: "exclamationmark.triangle",
                    title: "No known sensitivities",
                    message: "Add a food or ingredient you already know you're sensitive to. BiteClue will flag it whenever it shows up in something you scan or search.",
                    actionTitle: "Add Sensitivity"
                ) {
                    showingAdd = true
                }
            } else {
                List {
                    Section {
                        ForEach(sensitivities) { sensitivity in
                            row(for: sensitivity)
                        }
                        .onDelete(perform: delete)
                    } footer: {
                        Text("This list reflects what you've told BiteClue — it isn't something the app determined on its own.")
                    }
                }
            }
        }
        .navigationTitle("Known Sensitivities")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAdd = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add known sensitivity")
            }
        }
        .sheet(isPresented: $showingAdd) {
            AddKnownSensitivityView()
        }
    }

    private func row(for sensitivity: KnownSensitivity) -> some View {
        HStack(alignment: .top, spacing: Theme.Spacing.md) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.purple)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(sensitivity.ingredientName.capitalized)
                        .font(.headline)
                    Text(sensitivity.kind.rawValue)
                        .font(.caption)
                        .fontWeight(.medium)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.purple.opacity(0.15)))
                        .foregroundStyle(.purple)
                }
                if let notes = sensitivity.notes, !notes.isEmpty {
                    Text(notes)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 2)
    }

    private func delete(at offsets: IndexSet) {
        let persistence = PersistenceService(modelContext: modelContext)
        for index in offsets {
            try? persistence.deleteKnownSensitivity(sensitivities[index])
        }
    }
}

#Preview {
    NavigationStack { KnownSensitivitiesView() }
        .modelContainer(for: [Food.self, FoodLog.self, Symptom.self, SymptomLog.self, KnownSensitivity.self, DietPreference.self], inMemory: true)
}
