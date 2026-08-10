//
//  FoodSearchViewModel.swift
//  biteclue
//

import Foundation

@MainActor
@Observable
final class FoodSearchViewModel {
    var query: String = ""
    private(set) var results: [FoodSearchResult] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    private(set) var hasSearched = false

    private let foodService: FoodServicing
    private var searchTask: Task<Void, Never>?

    init(foodService: FoodServicing = FoodService()) {
        self.foodService = foodService
    }

    func queryChanged() {
        searchTask?.cancel()
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            results = []
            errorMessage = nil
            isLoading = false
            hasSearched = false
            return
        }

        searchTask = Task {
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled else { return }
            await performSearch(query: trimmed)
        }
    }

    private func performSearch(query: String) async {
        isLoading = true
        errorMessage = nil
        do {
            let found = try await foodService.searchFoods(query: query)
            guard !Task.isCancelled else { return }
            results = found
            hasSearched = true
        } catch {
            guard !Task.isCancelled else { return }
            results = []
            hasSearched = true
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Something went wrong. Please try again."
        }
        isLoading = false
    }
}
