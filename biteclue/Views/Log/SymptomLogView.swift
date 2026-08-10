//
//  SymptomLogView.swift
//  biteclue
//
//  Fast multi-select symptom logging: select symptoms, pick severity, set
//  when it started, optionally add notes, save. Designed to take only a
//  few seconds for a returning user.
//

import SwiftUI
import SwiftData

struct SymptomLogView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Symptom.name) private var allSymptoms: [Symptom]

    @State private var viewModel = SymptomLogViewModel()
    @State private var showingAddCustom = false
    @State private var customSymptomName = ""

    /// Most-recently-logged symptoms first; symptoms never logged fall back
    /// to alphabetical order (their existing `allSymptoms` order) at the end.
    private var orderedSymptoms: [Symptom] {
        allSymptoms.sorted { lhs, rhs in
            let lhsDate = lhs.logs?.map(\.dateStarted).max()
            let rhsDate = rhs.logs?.map(\.dateStarted).max()
            switch (lhsDate, rhsDate) {
            case let (lhsDate?, rhsDate?):
                return lhsDate > rhsDate
            case (.some, .none):
                return true
            case (.none, .some):
                return false
            case (.none, .none):
                return false
            }
        }
    }

    var body: some View {
        Form {
            Section {
                FlowLayout(spacing: 8) {
                    ForEach(orderedSymptoms) { symptom in
                        SymptomChip(
                            symptom: symptom,
                            isSelected: viewModel.isSelected(symptom)
                        ) {
                            viewModel.toggle(symptom)
                        }
                    }
                    Button {
                        showingAddCustom = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                                .frame(width: 16, height: 16)
                            Text("Custom")
                        }
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().strokeBorder(.tertiary))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 4)
            } header: {
                Text("What are you feeling?")
            } footer: {
                Text("Select all that apply.")
            }

            Section("How severe?") {
                SeveritySegmentedControl(selection: $viewModel.severity)
                    .padding(.vertical, 4)
            }

            Section("When did it start?") {
                DatePicker("Time started", selection: $viewModel.dateStarted, in: ...Date())
            }

            Section("Notes (optional)") {
                TextField("Anything else worth remembering", text: $viewModel.notes, axis: .vertical)
                    .lineLimit(2...4)
            }

            if let errorMessage = viewModel.errorMessage {
                Section {
                    Text(errorMessage).foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Log Symptoms")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    let persistence = PersistenceService(modelContext: modelContext)
                    if viewModel.save(persistence: persistence) {
                        dismiss()
                    }
                }
                .fontWeight(.semibold)
                .disabled(!viewModel.canSave)
            }
        }
        .alert("Add Custom Symptom", isPresented: $showingAddCustom) {
            TextField("Symptom name", text: $customSymptomName)
            Button("Cancel", role: .cancel) { customSymptomName = "" }
            Button("Add") {
                let persistence = PersistenceService(modelContext: modelContext)
                viewModel.addCustomSymptom(name: customSymptomName, persistence: persistence)
                customSymptomName = ""
            }
        }
    }
}

private struct SymptomChip: View {
    let symptom: Symptom
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symptom.iconName)
                    .frame(width: 16, height: 16)
                Text(symptom.name)
            }
            .font(.subheadline)
            .fontWeight(isSelected ? .semibold : .regular)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .background(
                Capsule().fill(isSelected ? Color.accentColor : Color(uiColor: .tertiarySystemFill))
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

#Preview {
    NavigationStack { SymptomLogView() }
        .modelContainer(for: [Food.self, FoodLog.self, Symptom.self, SymptomLog.self, KnownSensitivity.self, DietPreference.self], inMemory: true)
}
