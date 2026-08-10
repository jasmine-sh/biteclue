//
//  SymptomCard.swift
//  biteclue
//

import SwiftUI

struct SymptomCard: View {
    let symptomLog: SymptomLog

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.md) {
            Text(symptomLog.severity.emoji)
                .font(.system(size: 32))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(symptomLog.symptomNames.isEmpty ? "Symptom" : symptomLog.symptomNames)
                    .font(.headline)

                HStack(spacing: 6) {
                    Circle()
                        .fill(symptomLog.severity.color)
                        .frame(width: 8, height: 8)
                    Text(symptomLog.severity.label)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Text(AppDateFormat.time.string(from: symptomLog.dateStarted))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if let notes = symptomLog.notes, !notes.isEmpty {
                    Text(notes)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 0)
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }
}
