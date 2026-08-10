//
//  InsightsViewModel.swift
//  biteclue
//

import Foundation

@MainActor
@Observable
final class InsightsViewModel {
    private(set) var associations: [IngredientAssociation] = []
    private(set) var loggedSymptomNames: [String] = []
    private(set) var hasLoaded = false

    private let analysisService: IngredientAnalysisService

    init(analysisService: IngredientAnalysisService = IngredientAnalysisService()) {
        self.analysisService = analysisService
    }

    func refresh(persistence: PersistenceService) {
        let foodLogs = persistence.fetchAllFoodLogs()
        let symptomLogs = persistence.fetchAllSymptomLogs()
        associations = analysisService.analyze(foodLogs: foodLogs, symptomLogs: symptomLogs)
        let names = symptomLogs.flatMap { ($0.symptoms ?? []).map(\.name) }
        loggedSymptomNames = Array(Set(names)).sorted()
        hasLoaded = true
    }

    var possibleTriggers: [IngredientAssociation] {
        associations.filter { $0.tier > .insufficientData }
    }

    func symptomSummary(for name: String, persistence: PersistenceService) -> SymptomAssociationSummary {
        analysisService.analyzeSymptom(name, foodLogs: persistence.fetchAllFoodLogs(), symptomLogs: persistence.fetchAllSymptomLogs())
    }
}
