//
//  ProductDetailView.swift
//  biteclue
//
//  Shown after a search result or barcode scan. This is the "scan-to-
//  analysis" moment: product info first, then a check against the user's
//  own logged history — never a diagnosis, always framed as a possible
//  association.
//

import SwiftUI
import SwiftData

struct ProductDetailView: View {
    let result: FoodSearchResult
    /// True when this is showing a food the user already logged (reached by
    /// tapping a card on Home/History) rather than a fresh search/scan
    /// result — hides "Log This Food" so re-viewing an entry can't create a
    /// duplicate log.
    var hideLogButton = false

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ProductDetailViewModel
    @State private var showingLogSheet = false
    @State private var showingLoggedConfirmation = false

    init(result: FoodSearchResult, hideLogButton: Bool = false) {
        self.result = result
        self.hideLogButton = hideLogButton
        _viewModel = State(initialValue: ProductDetailViewModel(result: result))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                header

                knownSensitivityCallout

                dietPreferencesSection

                if result.hasIngredients {
                    ingredientsSection
                } else {
                    Text("No ingredients listed for this product.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .cardStyle()
                }

                historySection
            }
            .padding(Theme.Spacing.md)
            .padding(.bottom, 60)
        }
        .navigationTitle(result.name)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            viewModel.analyzeHistory(persistence: PersistenceService(modelContext: modelContext))
        }
        .safeAreaInset(edge: .bottom) {
            if !hideLogButton {
                logButton
            }
        }
        .sheet(isPresented: $showingLogSheet) {
            LogFoodDetailsSheet(foodName: result.name, defaultServing: result.servingSize) { date, serving, notes in
                let persistence = PersistenceService(modelContext: modelContext)
                if viewModel.logFood(dateEaten: date, servingAmount: serving, notes: notes, persistence: persistence) {
                    showingLoggedConfirmation = true
                }
            }
        }
        .alert("Logged", isPresented: $showingLoggedConfirmation) {
            Button("Done") { dismiss() }
            Button("Keep Browsing", role: .cancel) {}
        } message: {
            Text("\(result.name) was added to your timeline.")
        }
        .navigationDestination(for: IngredientAssociation.self) { association in
            IngredientDetailView(association: association)
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.md) {
            FoodImageView(url: result.imageURL, foodName: result.name, size: 72, cornerRadius: 14)

            VStack(alignment: .leading, spacing: 4) {
                Text(result.name)
                    .font(.title2.bold())
                if let brand = result.brand {
                    Text(brand)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 12) {
                    if let serving = result.servingSize {
                        Label(serving, systemImage: "scalemass")
                    }
                    if let barcode = result.barcode {
                        Label(barcode, systemImage: "barcode")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var knownSensitivityCallout: some View {
        if !viewModel.matchedSensitivities.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Label("Known Sensitivity", systemImage: "exclamationmark.triangle.fill")
                    .font(.headline)
                    .foregroundStyle(.purple)

                Text(sensitivitySummary)
                    .font(.subheadline)

                VStack(alignment: .leading, spacing: 4) {
                    ForEach(viewModel.matchedSensitivities) { sensitivity in
                        HStack(spacing: 6) {
                            Text(sensitivity.ingredientName.capitalized)
                                .fontWeight(.semibold)
                            Text("· \(sensitivity.kind.rawValue)")
                                .foregroundStyle(.secondary)
                        }
                        .font(.subheadline)
                    }
                }
            }
            .padding(Theme.Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .fill(Color.purple.opacity(0.12))
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .strokeBorder(Color.purple.opacity(0.4), lineWidth: 1.5)
            )
        }
    }

    private var sensitivitySummary: String {
        let count = viewModel.matchedSensitivities.count
        return "You've told BiteClue you're sensitive to \(count == 1 ? "an ingredient" : "\(count) ingredients") in this product."
    }

    @ViewBuilder
    private var dietPreferencesSection: some View {
        if !viewModel.dietFitResults.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Text("Dietary Preferences")
                    .font(.title3.bold())

                VStack(spacing: Theme.Spacing.sm) {
                    ForEach(viewModel.dietFitResults) { fit in
                        dietFitRow(fit)
                    }
                }

                Text("Based on common ingredients for each diet — not a certified or medical list. Always check the full label.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .padding(.top, 2)
            }
            .cardStyle()
        }
    }

    private func dietFitRow(_ fit: DietFitResult) -> some View {
        HStack(alignment: .top, spacing: Theme.Spacing.sm) {
            Image(systemName: fit.fits ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(fit.fits ? .green : .orange)

            VStack(alignment: .leading, spacing: 2) {
                Text(fit.dietType.rawValue)
                    .font(.subheadline.bold())
                if fit.fits {
                    Text("Appears to fit")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("May not fit — contains \(fit.matchedIngredients.map { $0.capitalized }.joined(separator: ", "))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var ingredientsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Ingredients")
                .font(.title3.bold())
            FlowLayout(spacing: 6) {
                ForEach(result.normalizedIngredients, id: \.self) { ingredient in
                    IngredientBadge(
                        name: ingredient,
                        tier: viewModel.tier(for: ingredient),
                        isKnownSensitivity: viewModel.isKnownSensitivity(ingredient)
                    )
                }
            }
        }
        .cardStyle()
    }

    @ViewBuilder
    private var historySection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Your Food History")
                .font(.title3.bold())

            switch viewModel.historyStatus {
            case .notEnoughHistory:
                Text("Keep logging foods and symptoms — future scans will be checked against your history.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

            case .noKnownAssociations:
                Label("No known associations", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(.green)
                Text("None of this product's ingredients have shown a pattern with your logged symptoms so far.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

            case .possibleAssociations(let count):
                Label(count == 1 ? "Possible association" : "Possible associations", systemImage: "exclamationmark.triangle.fill")
                    .font(.headline)
                    .foregroundStyle(.orange)
                Text("This product contains \(count) ingredient\(count == 1 ? "" : "s") that \(count == 1 ? "has" : "have") previously appeared in foods associated with your symptoms.")
                    .font(.subheadline)

                VStack(spacing: Theme.Spacing.sm) {
                    ForEach(viewModel.flaggedIngredients) { association in
                        NavigationLink(value: association) {
                            IngredientAssociationRow(association: association)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 4)
            }

            Text("These reflect possible associations based on your own logged history — not a medical diagnosis, allergy, or intolerance.")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .padding(.top, 2)
        }
        .cardStyle()
    }

    private var logButton: some View {
        Button {
            showingLogSheet = true
        } label: {
            Text("Log This Food")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .padding(.horizontal)
        .padding(.vertical, Theme.Spacing.sm)
        .background(.bar)
    }
}

#Preview {
    NavigationStack {
        ProductDetailView(result: FoodSearchResult(
            name: "Greek Yogurt",
            brand: "Chobani",
            barcode: "1234567890",
            ingredientsRawText: "Milk, Cultures",
            normalizedIngredients: ["milk", "cultures"],
            servingSize: "1 cup",
            servingUnit: nil,
            source: .openFoodFacts
        ))
    }
    .modelContainer(for: [Food.self, FoodLog.self, Symptom.self, SymptomLog.self, KnownSensitivity.self, DietPreference.self], inMemory: true)
}
