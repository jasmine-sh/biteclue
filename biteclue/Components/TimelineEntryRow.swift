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

    var body: some View {
        switch entry {
        case .food(let log):
            FoodCard(foodLog: log, associationLookup: associationLookup, knownSensitivities: knownSensitivities)
        case .symptom(let log):
            SymptomCard(symptomLog: log)
        }
    }
}
