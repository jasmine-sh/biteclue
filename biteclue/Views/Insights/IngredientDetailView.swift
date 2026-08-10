//
//  IngredientDetailView.swift
//  biteclue
//

import SwiftUI

struct IngredientDetailView: View {
    let association: IngredientAssociation

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                header
                statsCard
                symptomsCard
                if let window = association.mostCommonOnsetWindow {
                    onsetCard(window)
                }
                disclaimerCard
            }
            .padding(Theme.Spacing.md)
        }
        .navigationTitle(association.ingredient.capitalized)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            AssociationBadge(tier: association.tier)
            Text(association.tier.shortExplanation)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(association.summarySentence)
                .font(.subheadline)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var statsCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("The Numbers")
                .font(.headline)
            statRow(label: "Foods with \(association.ingredient)", value: "\(association.totalExposures)")
            statRow(label: "…followed by symptoms", value: "\(association.symptomAssociatedExposures)")
            statRow(label: "Foods without \(association.ingredient)", value: "\(association.baselineExposures)")
            statRow(label: "…followed by symptoms", value: "\(association.baselineSymptomExposures)")
            Divider()
            statRow(label: "Confidence", value: association.confidence.rawValue)
        }
        .cardStyle()
    }

    private func statRow(label: String, value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.bold())
        }
    }

    @ViewBuilder
    private var symptomsCard: some View {
        if !association.associatedSymptoms.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Text("Commonly Associated Symptoms")
                    .font(.headline)
                ForEach(association.associatedSymptoms) { frequency in
                    HStack {
                        Text(frequency.symptomName)
                        Spacer()
                        Text("\(frequency.count) exposure\(frequency.count == 1 ? "" : "s")")
                            .foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                }
            }
            .cardStyle()
        }
    }

    private func onsetCard(_ window: AnalysisTimeWindow) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Typical Onset")
                .font(.headline)
            Text("Symptoms most often began \(window.label) after eating.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .cardStyle()
    }

    private var disclaimerCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Not a diagnosis", systemImage: "exclamationmark.shield")
                .font(.subheadline.bold())
            Text("Foods often contain several ingredients together, so this doesn't isolate \(association.ingredient) as a sole cause. If symptoms persist, consider discussing them with a healthcare provider.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .cardStyle()
    }
}

#Preview {
    NavigationStack {
        IngredientDetailView(association: IngredientAssociation(
            ingredient: "milk",
            totalExposures: 12,
            symptomAssociatedExposures: 8,
            baselineExposures: 20,
            baselineSymptomExposures: 3,
            associationScore: 0.53,
            tier: .possibleAssociation,
            confidence: .medium,
            associatedSymptoms: [SymptomFrequency(symptomName: "Bloating", count: 7)],
            mostCommonOnsetWindow: .twoToSixHours
        ))
    }
}
