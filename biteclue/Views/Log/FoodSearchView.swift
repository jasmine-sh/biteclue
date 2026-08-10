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
        List(viewModel.results) { result in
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
        .listStyle(.plain)
        .overlay {
            if viewModel.isLoading && viewModel.results.isEmpty {
                LoadingView(message: "Searching…")
            } else if let error = viewModel.errorMessage {
                EmptyStateView(
                    systemImage: "wifi.slash",
                    title: "Search failed",
                    message: error,
                    actionTitle: "Try Again",
                    action: viewModel.queryChanged
                )
            } else if viewModel.hasSearched && viewModel.results.isEmpty {
                VStack(spacing: Theme.Spacing.md) {
                    EmptyStateView(
                        systemImage: "magnifyingglass",
                        title: "No results",
                        message: "We couldn't find that food. Try a different search or enter it manually."
                    )
                    NavigationLink("Enter Manually", destination: ManualFoodEntryView())
                        .buttonStyle(.borderedProminent)
                }
            } else if viewModel.results.isEmpty {
                EmptyStateView(
                    systemImage: "magnifyingglass",
                    title: "Search for a food",
                    message: "Search by name to find ingredients and nutrition info."
                )
            }
        }
        .navigationTitle("Search")
        .searchable(text: $viewModel.query, prompt: "Search foods, e.g. \"greek yogurt\"")
        .onChange(of: viewModel.query) { _, _ in viewModel.queryChanged() }
        .navigationDestination(item: $selectedResult) { result in
            ProductDetailView(result: result)
        }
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
        .modelContainer(for: [Food.self, FoodLog.self, Symptom.self, SymptomLog.self], inMemory: true)
}
