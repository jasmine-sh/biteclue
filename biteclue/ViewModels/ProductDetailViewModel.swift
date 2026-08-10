//
//  ProductDetailViewModel.swift
//  biteclue
//
//  Drives the "scan/search → product → personalized warning" experience:
//  shows the product, then checks its ingredients against the user's own
//  analyzed history so far. Never claims a diagnosis — only ever surfaces
//  what the user's own logged patterns suggest.
//

import Foundation

@MainActor
@Observable
final class ProductDetailViewModel {
    enum HistoryStatus {
        case notEnoughHistory
        case noKnownAssociations
        case possibleAssociations(count: Int)
    }

    let result: FoodSearchResult
    private(set) var flaggedIngredients: [IngredientAssociation] = []
    /// Ingredients in this product that match a sensitivity the user told
    /// the app about directly (Settings > Known Sensitivities) — independent
    /// of logged history, so this is populated even with zero food logs.
    private(set) var matchedSensitivities: [KnownSensitivity] = []
    private(set) var hasAnalyzed = false
    private(set) var didLog = false
    var logErrorMessage: String?

    private let analysisService: IngredientAnalysisService

    init(result: FoodSearchResult, analysisService: IngredientAnalysisService = IngredientAnalysisService()) {
        self.result = result
        self.analysisService = analysisService
    }

    func analyzeHistory(persistence: PersistenceService) {
        let sensitivities = persistence.fetchAllKnownSensitivities()
        matchedSensitivities = sensitivities.filter { sensitivity in
            result.normalizedIngredients.contains { sensitivity.matches(ingredient: $0) }
        }

        let foodLogs = persistence.fetchAllFoodLogs()
        let symptomLogs = persistence.fetchAllSymptomLogs()
        guard !foodLogs.isEmpty else {
            hasAnalyzed = true
            return
        }
        let allAssociations = analysisService.analyze(foodLogs: foodLogs, symptomLogs: symptomLogs)
        let associationsByIngredient = Dictionary(uniqueKeysWithValues: allAssociations.map { ($0.ingredient, $0) })

        flaggedIngredients = result.normalizedIngredients
            .compactMap { associationsByIngredient[$0] }
            .filter { $0.tier > .insufficientData }
            .sorted { $0.tier > $1.tier }
        hasAnalyzed = true
    }

    func tier(for ingredient: String) -> AssociationTier? {
        flaggedIngredients.first { $0.ingredient == ingredient }?.tier
    }

    func isKnownSensitivity(_ ingredient: String) -> Bool {
        KnownSensitivity.matching(ingredient, in: matchedSensitivities)
    }

    var historyStatus: HistoryStatus {
        guard hasAnalyzed else { return .notEnoughHistory }
        guard !flaggedIngredients.isEmpty else { return .noKnownAssociations }
        return .possibleAssociations(count: flaggedIngredients.count)
    }

    @discardableResult
    func logFood(dateEaten: Date, servingAmount: String?, notes: String?, persistence: PersistenceService) -> Bool {
        do {
            let food = try persistence.findOrCreateFood(from: result)
            try persistence.logFood(food, dateEaten: dateEaten, servingAmount: servingAmount, notes: notes)
            didLog = true
            return true
        } catch {
            logErrorMessage = "Couldn't save this food. Please try again."
            return false
        }
    }
}
