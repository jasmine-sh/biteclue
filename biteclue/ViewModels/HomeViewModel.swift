//
//  HomeViewModel.swift
//  biteclue
//
//  Computes the "Possible Triggers" teaser shown on Home. Pure presentation
//  logic over data supplied by the view — the actual statistics come from
//  `IngredientAnalysisService`.
//

import Foundation

@MainActor
@Observable
final class HomeViewModel {
    private(set) var topTriggers: [IngredientAssociation] = []
    /// Every ingredient with a notable association, not just the top-3
    /// teaser — used to highlight ingredient badges on food cards.
    private(set) var associationLookup: [String: AssociationTier] = [:]
    private let analysisService: IngredientAnalysisService

    init(analysisService: IngredientAnalysisService = IngredientAnalysisService()) {
        self.analysisService = analysisService
    }

    func refreshTriggers(foodLogs: [FoodLog], symptomLogs: [SymptomLog]) {
        let associations = analysisService.analyze(foodLogs: foodLogs, symptomLogs: symptomLogs)
        let notable = associations.filter { $0.tier > .insufficientData }
        topTriggers = Array(notable.prefix(3))
        associationLookup = Dictionary(uniqueKeysWithValues: notable.map { ($0.ingredient, $0.tier) })
    }
}
