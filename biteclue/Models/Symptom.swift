//
//  Symptom.swift
//  biteclue
//
//  A symptom type the user can select when logging how they feel.
//  Ships with a common starter set; users may add their own.
//

import Foundation
import SwiftData

@Model
final class Symptom {
    var id: UUID = UUID()
    var name: String = ""
    var iconName: String = "questionmark.circle"
    var isCustom: Bool = false
    var dateAdded: Date = Date()

    @Relationship(inverse: \SymptomLog.symptoms)
    var logs: [SymptomLog]? = []

    init(
        id: UUID = UUID(),
        name: String,
        iconName: String = "questionmark.circle",
        isCustom: Bool = false,
        dateAdded: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.isCustom = isCustom
        self.dateAdded = dateAdded
    }
}

enum DefaultSymptom: String, CaseIterable {
    case bloating = "Bloating"
    case gas = "Gas"
    case abdominalPain = "Abdominal Pain"
    case nausea = "Nausea"
    case diarrhea = "Diarrhea"
    case constipation = "Constipation"
    case headache = "Headache"
    case fatigue = "Fatigue"
    case skinIrritation = "Skin Irritation"
    case heartburn = "Heartburn"
    case other = "Other"

    var iconName: String {
        switch self {
        case .bloating: return "wind"
        case .gas: return "aqi.medium"
        case .abdominalPain: return "bolt.heart"
        case .nausea: return "ring.dashed"
        case .diarrhea: return "drop.triangle"
        case .constipation: return "sensor.radiowaves.left.and.right.fill"
        case .headache: return "brain.head.profile"
        case .fatigue: return "battery.25"
        case .skinIrritation: return "hand.raised"
        case .heartburn: return "flame"
        case .other: return "questionmark.circle"
        }
    }
}
