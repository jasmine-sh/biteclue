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
    private let analysisService: IngredientAnalysisService

    init(analysisService: IngredientAnalysisService = IngredientAnalysisService()) {
        self.analysisService = analysisService
    }

    func refreshTriggers(foodLogs: [FoodLog], symptomLogs: [SymptomLog]) {
        let associations = analysisService.analyze(foodLogs: foodLogs, symptomLogs: symptomLogs)
        topTriggers = Array(associations.filter { $0.tier > .insufficientData }.prefix(3))
    }
}
