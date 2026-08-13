//
//  TimelineEntryRow.swift
//  biteclue
//
//  Renders a single chronological entry — either a food or a symptom — for
//  the History and Home timelines.
//

import SwiftUI

struct TimelineEntryRow: View {
    let entry: TimelineEntry
    var associationLookup: [String: AssociationTier] = [:]
    var knownSensitivities: [KnownSensitivity] = []
    var onSelectFood: ((Food) -> Void)? = nil

    var body: some View {
        switch entry {
        case .food(let log):
            if let food = log.food, let onSelectFood {
                Button {
                    onSelectFood(food)
                } label: {
                    FoodCard(foodLog: log, associationLookup: associationLookup, knownSensitivities: knownSensitivities)
                }
                .buttonStyle(.plain)
            } else {
                FoodCard(foodLog: log, associationLookup: associationLookup, knownSensitivities: knownSensitivities)
            }
        case .symptom(let log):
            SymptomCard(symptomLog: log)
        }
    }
}
