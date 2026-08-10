//
//  SymptomCard.swift
//  biteclue
//

import SwiftUI

struct SymptomCard: View {
    let symptomLog: SymptomLog

    private var symptoms: [Symptom] { symptomLog.symptoms ?? [] }

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.md) {
            symptomIcon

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

    /// Shows the icon of the (first) logged symptom, tinted by severity,
    /// with a small badge for how many additional symptoms were logged
    /// alongside it.
    private var symptomIcon: some View {
        ZStack(alignment: .bottomTrailing) {
            Circle()
                .fill(symptomLog.severity.color.opacity(0.15))
                .frame(width: 44, height: 44)
                .overlay(
                    Image(systemName: symptoms.first?.iconName ?? "questionmark.circle")
                        .font(.system(size: 20))
                        .foregroundStyle(symptomLog.severity.color)
                )

            if symptoms.count > 1 {
                Text("+\(symptoms.count - 1)")
                    .font(.system(size: 10, weight: .bold))
                    .padding(4)
                    .background(Circle().fill(Color(uiColor: .secondarySystemGroupedBackground)))
                    .overlay(Circle().strokeBorder(.background, lineWidth: 2))
                    .offset(x: 4, y: 4)
            }
        }
        .accessibilityHidden(true)
    }
}
