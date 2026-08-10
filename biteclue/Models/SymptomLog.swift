//
//  SymptomLog.swift
//  biteclue
//
//  A single instance of the user experiencing one or more symptoms.
//

import Foundation
import SwiftData

enum SymptomSeverity: Int, Codable, CaseIterable, Comparable, Identifiable {
    case mild = 1
    case moderate = 2
    case severe = 3
    case veryServere = 4

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .mild: return "Mild"
        case .moderate: return "Moderate"
        case .severe: return "Severe"
        case .veryServere: return "Very Severe"
        }
    }

    static func < (lhs: SymptomSeverity, rhs: SymptomSeverity) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

@Model
final class SymptomLog {
    var id: UUID = UUID()
    var symptoms: [Symptom]? = []
    private var severityRawValue: Int = SymptomSeverity.moderate.rawValue
    var severity: SymptomSeverity {
        get { SymptomSeverity(rawValue: severityRawValue) ?? .moderate }
        set { severityRawValue = newValue.rawValue }
    }
    var dateStarted: Date = Date()
    var notes: String?
    /// Marks logs created by the optional demo dataset so they can be
    /// cleared without touching real user data.
    var isSampleData: Bool = false

    init(
        id: UUID = UUID(),
        symptoms: [Symptom],
        severity: SymptomSeverity = .moderate,
        dateStarted: Date = Date(),
        notes: String? = nil,
        isSampleData: Bool = false
    ) {
        self.id = id
        self.symptoms = symptoms
        self.severityRawValue = severity.rawValue
        self.dateStarted = dateStarted
        self.notes = notes
        self.isSampleData = isSampleData
    }

    var symptomNames: String {
        (symptoms ?? []).map(\.name).joined(separator: ", ")
    }
}
