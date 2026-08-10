//
//  SymptomInsightView.swift
//  biteclue
//
//  "Browse by symptom" — given a symptom the user has logged, which
//  ingredients most often preceded it.
//

import SwiftUI

struct SymptomInsightView: View {
    let symptomName: String

    @Environment(\.modelContext) private var modelContext
    @State private var summary: SymptomAssociationSummary?
    private let analysisService = IngredientAnalysisService()

    var body: some View {
        Group {
            if let summary {
                if summary.topIngredients.isEmpty {
                    EmptyStateView(
                        systemImage: "questionmark.circle",
                        title: "Not enough data yet",
                        message: "Keep logging to find ingredients possibly linked to \(symptomName.lowercased())."
                    )
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                            Text("Occurred \(summary.totalOccurrences) time\(summary.totalOccurrences == 1 ? "" : "s")")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)

                            Text("Possible Associated Ingredients")
                                .font(.title3.bold())

                            VStack(spacing: Theme.Spacing.sm) {
                                ForEach(Array(summary.topIngredients.enumerated()), id: \.element.id) { index, association in
                                    NavigationLink(value: association) {
                                        HStack(alignment: .top, spacing: Theme.Spacing.sm) {
                                            Text("\(index + 1)")
                                                .font(.headline)
                                                .foregroundStyle(.secondary)
                                                .frame(width: 20)
                                            IngredientAssociationRow(association: association)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(Theme.Spacing.md)
                    }
                }
            } else {
                LoadingView(message: "Analyzing…")
            }
        }
        .navigationTitle(symptomName)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            let persistence = PersistenceService(modelContext: modelContext)
            summary = analysisService.analyzeSymptom(
                symptomName,
                foodLogs: persistence.fetchAllFoodLogs(),
                symptomLogs: persistence.fetchAllSymptomLogs()
            )
        }
        .navigationDestination(for: IngredientAssociation.self) { association in
            IngredientDetailView(association: association)
        }
    }
}
