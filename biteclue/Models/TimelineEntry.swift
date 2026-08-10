//
//  TimelineEntry.swift
//  biteclue
//
//  Unifies FoodLog and SymptomLog into a single chronological feed for the
//  History and Home screens.
//

import Foundation

enum TimelineEntry: Identifiable {
    case food(FoodLog)
    case symptom(SymptomLog)

    var id: String {
        switch self {
        case .food(let log): return "food-\(log.id.uuidString)"
        case .symptom(let log): return "symptom-\(log.id.uuidString)"
        }
    }

    var date: Date {
        switch self {
        case .food(let log): return log.dateEaten
        case .symptom(let log): return log.dateStarted
        }
    }
}
