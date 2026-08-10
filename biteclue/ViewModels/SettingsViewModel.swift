//
//  SettingsViewModel.swift
//  biteclue
//

import Foundation
import SwiftData

enum ExportFormat: String, CaseIterable, Identifiable {
    case json = "JSON"
    case csv = "CSV"
    var id: String { rawValue }
    var fileExtension: String { self == .json ? "json" : "csv" }
}

@MainActor
@Observable
final class SettingsViewModel {
    private(set) var customSymptoms: [Symptom] = []
    private(set) var hasSampleData = false
    var errorMessage: String?

    func refresh(persistence: PersistenceService) {
        customSymptoms = persistence.fetchAllSymptoms().filter(\.isCustom)
        hasSampleData = persistence.hasSampleData
    }

    func deleteSymptom(_ symptom: Symptom, persistence: PersistenceService) {
        do {
            try persistence.deleteSymptom(symptom)
        } catch {
            errorMessage = "Couldn't remove that symptom."
        }
        refresh(persistence: persistence)
    }

    func deleteAllData(persistence: PersistenceService) {
        do {
            try persistence.deleteAllData()
        } catch {
            errorMessage = "Couldn't delete your data. Please try again."
        }
        refresh(persistence: persistence)
    }

    func toggleSampleData(modelContext: ModelContext, persistence: PersistenceService) {
        if hasSampleData {
            do {
                try persistence.deleteSampleData()
            } catch {
                errorMessage = "Couldn't remove sample data."
            }
        } else {
            SeedDataService.generateSampleDataIfNeeded(context: modelContext)
        }
        refresh(persistence: persistence)
    }

    func exportFileURL(format: ExportFormat, persistence: PersistenceService) -> URL? {
        let filename = "biteclue-export.\(format.fileExtension)"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            switch format {
            case .json:
                let data = try persistence.exportJSON()
                try data.write(to: url, options: .atomic)
            case .csv:
                let csv = persistence.exportCSV()
                try csv.write(to: url, atomically: true, encoding: .utf8)
            }
            return url
        } catch {
            errorMessage = "Couldn't export your data. Please try again."
            return nil
        }
    }
}
