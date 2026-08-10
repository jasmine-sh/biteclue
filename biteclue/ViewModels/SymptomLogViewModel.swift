//
//  SymptomLogViewModel.swift
//  biteclue
//

import Foundation

@MainActor
@Observable
final class SymptomLogViewModel {
    var selectedSymptoms: Set<Symptom> = []
    var severity: SymptomSeverity = .moderate
    var dateStarted: Date = Date()
    var notes: String = ""

    private(set) var errorMessage: String?

    var canSave: Bool { !selectedSymptoms.isEmpty }

    func isSelected(_ symptom: Symptom) -> Bool {
        selectedSymptoms.contains(symptom)
    }

    func toggle(_ symptom: Symptom) {
        if selectedSymptoms.contains(symptom) {
            selectedSymptoms.remove(symptom)
        } else {
            selectedSymptoms.insert(symptom)
        }
    }

    @discardableResult
    func save(persistence: PersistenceService) -> Bool {
        guard canSave else { return false }
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try persistence.saveSymptomLog(
                symptoms: Array(selectedSymptoms),
                severity: severity,
                dateStarted: dateStarted,
                notes: trimmedNotes.isEmpty ? nil : trimmedNotes
            )
            return true
        } catch {
            errorMessage = "Couldn't save this symptom log. Please try again."
            return false
        }
    }

    @discardableResult
    func addCustomSymptom(name: String, persistence: PersistenceService) -> Symptom? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        guard let created = try? persistence.createCustomSymptom(name: trimmed) else { return nil }
        selectedSymptoms.insert(created)
        return created
    }
}
