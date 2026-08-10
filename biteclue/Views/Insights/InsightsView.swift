//
//  InsightsView.swift
//  biteclue
//
//  The "Insights" tab: ranked possible triggers, plus the ability to browse
//  by symptom. Every number here is derived from the user's own logged
//  history — nothing here is a diagnosis.
//

import SwiftUI
import SwiftData
import Charts

private struct SymptomBrowseTarget: Hashable {
    let name: String
}

struct InsightsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var allFoodLogs: [FoodLog]
    @Query private var allSymptomLogs: [SymptomLog]

    @State private var viewModel = InsightsViewModel()

    var body: some View {
        Group {
            if !viewModel.hasLoaded {
                LoadingView(message: "Analyzing your history…")
            } else if allFoodLogs.isEmpty || allSymptomLogs.isEmpty {
                EmptyStateView(
                    systemImage: "chart.bar",
                    title: "Not enough data yet",
                    message: "Keep logging foods and symptoms. We'll look for patterns as your history grows."
                )
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                        disclaimerCard
                        possibleTriggersSection
                        browseBySymptomSection
                    }
                    .padding(Theme.Spacing.md)
                }
            }
        }
        .navigationTitle("Insights")
        .task { refresh() }
        .onChange(of: allFoodLogs.count) { _, _ in refresh() }
        .onChange(of: allSymptomLogs.count) { _, _ in refresh() }
        .navigationDestination(for: IngredientAssociation.self) { association in
            IngredientDetailView(association: association)
        }
        .navigationDestination(for: SymptomBrowseTarget.self) { target in
            SymptomInsightView(symptomName: target.name)
        }
    }

    private func refresh() {
        viewModel.refresh(persistence: PersistenceService(modelContext: modelContext))
    }

    private var disclaimerCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Possible associations, not diagnoses", systemImage: "info.circle.fill")
                .font(.subheadline.bold())
            Text("These patterns come from your own logged history and may involve foods with several ingredients in common. This isn't a medical diagnosis, allergy test, or intolerance confirmation.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    @ViewBuilder
    private var possibleTriggersSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Possible Triggers")
                .font(.title3.bold())

            if viewModel.possibleTriggers.isEmpty {
                Text("No ingredients have shown a meaningful pattern yet. This updates automatically as you keep logging.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                if viewModel.possibleTriggers.count > 1 {
                    exposureChart
                        .cardStyle()
                }
                VStack(spacing: Theme.Spacing.sm) {
                    ForEach(viewModel.possibleTriggers) { association in
                        NavigationLink(value: association) {
                            IngredientAssociationRow(association: association)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private struct ExposureBar: Identifiable {
        let id = UUID()
        let ingredient: String
        let category: String
        let count: Int
    }

    private var exposureChart: some View {
        let topFive = Array(viewModel.possibleTriggers.prefix(5))
        let bars = topFive.flatMap { association in
            [
                ExposureBar(ingredient: association.ingredient.capitalized, category: "Total exposures", count: association.totalExposures),
                ExposureBar(ingredient: association.ingredient.capitalized, category: "Followed by symptoms", count: association.symptomAssociatedExposures),
            ]
        }

        return VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Exposures vs. Symptom Frequency")
                .font(.subheadline.bold())
            Chart(bars) { bar in
                BarMark(
                    x: .value("Count", bar.count),
                    y: .value("Ingredient", bar.ingredient)
                )
                .foregroundStyle(by: .value("Category", bar.category))
                .position(by: .value("Category", bar.category))
            }
            .chartLegend(position: .bottom, spacing: 8)
            .frame(height: CGFloat(topFive.count) * 46 + 40)
        }
    }

    @ViewBuilder
    private var browseBySymptomSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Symptoms")
                .font(.title3.bold())

            if viewModel.loggedSymptomNames.isEmpty {
                Text("No symptoms logged yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: Theme.Spacing.xs) {
                    ForEach(viewModel.loggedSymptomNames, id: \.self) { name in
                        NavigationLink(value: SymptomBrowseTarget(name: name)) {
                            HStack {
                                Text(name)
                                    .font(.body)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, Theme.Spacing.sm)
                            .padding(.horizontal, Theme.Spacing.md)
                        }
                        .buttonStyle(.plain)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                                .fill(Color(uiColor: .secondarySystemGroupedBackground))
                        )
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack { InsightsView() }
        .modelContainer(for: [Food.self, FoodLog.self, Symptom.self, SymptomLog.self, KnownSensitivity.self, DietPreference.self], inMemory: true)
}
