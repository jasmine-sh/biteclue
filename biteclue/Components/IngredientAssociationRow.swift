//
//  IngredientAssociationRow.swift
//  biteclue
//
//  Compact row summarizing one ingredient's association, used on Home and
//  in the Insights "Possible Triggers" list.
//

import SwiftUI

struct IngredientAssociationRow: View {
    let association: IngredientAssociation

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 6) {
                Text(association.ingredient.capitalized)
                    .font(.headline)
                AssociationBadge(tier: association.tier, compact: true)
                Text("\(association.symptomAssociatedExposures) / \(association.totalExposures) exposures followed by symptoms")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let topSymptom = association.associatedSymptoms.first {
                    Text("Common symptom: \(topSymptom.symptomName)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }
}
