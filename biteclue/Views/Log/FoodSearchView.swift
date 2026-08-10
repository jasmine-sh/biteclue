//
//  FoodSearchView.swift
//  biteclue
//

import SwiftUI
import SwiftData

struct FoodSearchView: View {
    @State private var viewModel = FoodSearchViewModel(
        foodService: UITestSupport.isMockingFoodService ? MockFoodService() : FoodService()
    )
    @State private var selectedResult: FoodSearchResult?
    @Environment(\.dismissSearch) private var dismissSearch

    @Query(sort: \FoodLog.dateEaten, order: .reverse) private var recentFoodLogs: [FoodLog]

    private var trimmedQuery: String {
        viewModel.query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// All previously logged foods, deduplicated, most-recent occurrence
    /// first.
    private var allLoggedFoods: [Food] {
        var seen = Set<Food>()
        var results: [Food] = []
        for log in recentFoodLogs {
            guard let food = log.food, !seen.contains(food) else { continue }
            seen.insert(food)
            results.append(food)
        }
        return results
    }

    /// Most recently eaten foods, shown before the user has typed anything,
    /// so they can quickly re-log something without searching or scanning.
    private var recentFoodResults: [FoodSearchResult] {
        allLoggedFoods.prefix(10).map(FoodSearchResult.init(food:))
    }

    /// Previously logged foods whose name or brand matches what's been
    /// typed so far, e.g. typing "cho" surfaces a Chobani yogurt logged
    /// yesterday even before the live search finishes. Shown above the
    /// live API results since the user has already vouched for these by
    /// logging them before.
    private var matchingLoggedFoods: [FoodSearchResult] {
        guard !trimmedQuery.isEmpty else { return [] }
        let lowered = trimmedQuery.lowercased()
        return allLoggedFoods
            .filter { food in
                food.name.lowercased().contains(lowered) || (food.brand?.lowercased().contains(lowered) ?? false)
            }
            .map(FoodSearchResult.init(food:))
    }

    /// Live API results, minus anything already shown in
    /// `matchingLoggedFoods` (matched by barcode) so the same product
    /// doesn't appear twice.
    private var freshSearchResults: [FoodSearchResult] {
        let loggedBarcodes = Set(matchingLoggedFoods.compactMap(\.barcode))
        guard !loggedBarcodes.isEmpty else { return viewModel.results }
        return viewModel.results.filter { result in
            guard let barcode = result.barcode else { return true }
            return !loggedBarcodes.contains(barcode)
        }
    }

    var body: some View {
        // The List stays mounted at all times (empty/loading/error states are
        // layered on top via `.overlay` instead of swapping it out for a
        // different view) and selecting a row navigates programmatically
        // rather than via NavigationLink(value:). While `.searchable`'s
        // search field is focused, a NavigationLink push and the search
        // bar's own dismiss transition fire in the same run loop turn and
        // UIKit silently drops the push (the row visibly registers the tap
        // as "Selected" but never navigates). Dismissing search first and
        // pushing on the next run loop tick avoids that collision.
        List {
            if trimmedQuery.isEmpty {
                if !recentFoodResults.isEmpty {
                    Section("Recently Logged") {
                        ForEach(recentFoodResults) { result in
                            resultRow(result)
                        }
                    }
                }
            } else if !matchingLoggedFoods.isEmpty {
                Section("From Your History") {
                    ForEach(matchingLoggedFoods) { result in
                        resultRow(result)
                    }
                }
                if !freshSearchResults.isEmpty {
                    Section("Search Results") {
                        ForEach(freshSearchResults) { result in
                            resultRow(result)
                        }
                    }
                }
            } else {
                ForEach(freshSearchResults) { result in
                    resultRow(result)
                }
            }
        }
        .listStyle(.plain)
        .overlay {
            if viewModel.isLoading && viewModel.results.isEmpty && matchingLoggedFoods.isEmpty {
                LoadingView(message: "Searching…")
            } else if let error = viewModel.errorMessage, matchingLoggedFoods.isEmpty {
                EmptyStateView(
                    systemImage: "wifi.slash",
                    title: "Search failed",
                    message: error,
                    actionTitle: "Try Again",
                    action: viewModel.queryChanged
                )
            } else if !trimmedQuery.isEmpty && viewModel.hasSearched && viewModel.results.isEmpty && matchingLoggedFoods.isEmpty {
                VStack(spacing: Theme.Spacing.md) {
                    EmptyStateView(
                        systemImage: "magnifyingglass",
                        title: "No results",
                        message: "We couldn't find that food. Try a different search or enter it manually."
                    )
                    NavigationLink("Enter Manually", destination: ManualFoodEntryView())
                        .buttonStyle(.borderedProminent)
                }
            } else if trimmedQuery.isEmpty && recentFoodResults.isEmpty {
                EmptyStateView(
                    systemImage: "magnifyingglass",
                    title: "Search for a food",
                    message: "Search by name to find ingredients and nutrition info."
                )
            }
        }
        .navigationTitle("Search")
        .searchable(
            text: $viewModel.query,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Search foods, e.g. \"greek yogurt\""
        )
        .onChange(of: viewModel.query) { _, _ in viewModel.queryChanged() }
        .navigationDestination(item: $selectedResult) { result in
            ProductDetailView(result: result)
        }
    }

    private func resultRow(_ result: FoodSearchResult) -> some View {
        Button {
            dismissSearch()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                selectedResult = result
            }
        } label: {
            FoodResultRow(result: result)
        }
        .buttonStyle(.plain)
    }
}

private struct FoodResultRow: View {
    let result: FoodSearchResult

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.md) {
            FoodImageView(url: result.imageURL, foodName: result.name, size: 50)

            VStack(alignment: .leading, spacing: 4) {
                Text(result.name)
                    .font(.headline)
                if let brand = result.brand {
                    Text(brand)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 8) {
                    if let serving = result.servingSize {
                        Label(serving, systemImage: "scalemass")
                    }
                    if result.hasIngredients {
                        Label("Ingredients listed", systemImage: "list.bullet")
                    } else {
                        Label("No ingredients listed", systemImage: "questionmark.circle")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack { FoodSearchView() }
        .modelContainer(for: [Food.self, FoodLog.self, Symptom.self, SymptomLog.self, KnownSensitivity.self, DietPreference.self], inMemory: true)
}
