//
//  IngredientAnalysisServiceTests.swift
//  biteclueTests
//
//  Focused on the analysis engine, since incorrect analysis could mislead
//  users about their own health patterns.
//

import Testing
import Foundation
@testable import biteclue

@Suite("IngredientAnalysisService")
struct IngredientAnalysisServiceTests {

    // MARK: - Helpers

    private func makeFood(name: String, ingredients: [String]) -> Food {
        Food(name: name, normalizedIngredients: ingredients, source: .manualEntry)
    }

    /// `daysAgo` intentionally spans huge, non-overlapping ranges between
    /// different food groups in these tests so that one food's symptom
    /// window can never bleed into another's — the engine only ever
    /// excludes symptoms strictly outside a 24h window, so two exposures
    /// less than 24h apart legitimately share credit for a symptom that
    /// follows both, which would make assertions about exact counts
    /// flaky if we weren't careful about spacing here.
    private func makeFoodLog(food: Food, daysAgo: Int, hour: Int = 12) -> FoodLog {
        let day = Calendar.current.date(byAdding: .day, value: -daysAgo, to: Date())!
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: day)!
        return FoodLog(food: food, dateEaten: date)
    }

    private func makeSymptom(_ name: String) -> Symptom {
        Symptom(name: name)
    }

    private func makeSymptomLog(_ symptoms: [Symptom], after foodLog: FoodLog, delayHours: Double, severity: SymptomSeverity = .moderate) -> SymptomLog {
        SymptomLog(symptoms: symptoms, severity: severity, dateStarted: foodLog.dateEaten.addingTimeInterval(delayHours * 3600))
    }

    // MARK: - No data

    @Test("No logged history produces no associations")
    func noData() {
        let service = IngredientAnalysisService()
        let result = service.analyze(foodLogs: [], symptomLogs: [])
        #expect(result.isEmpty)
    }

    // MARK: - One exposure

    @Test("A single exposure is never enough to draw a conclusion")
    func singleExposure() throws {
        let service = IngredientAnalysisService()
        let milk = makeFood(name: "Milk", ingredients: ["milk"])
        let log = makeFoodLog(food: milk, daysAgo: 1)
        let bloating = makeSymptom("Bloating")
        let symptomLog = makeSymptomLog([bloating], after: log, delayHours: 2)

        let result = service.analyze(foodLogs: [log], symptomLogs: [symptomLog])
        let milkAssociation = try #require(result.first { $0.ingredient == "milk" })
        #expect(milkAssociation.tier == .insufficientData)
    }

    // MARK: - Multiple exposures / repeated association

    @Test("Repeated symptom-associated exposures rise above insufficient data")
    func repeatedAssociationRisesAboveInsufficientData() throws {
        let service = IngredientAnalysisService()
        let milk = makeFood(name: "Milk", ingredients: ["milk"])
        let bloating = makeSymptom("Bloating")
        var foodLogs: [FoodLog] = []
        var symptomLogs: [SymptomLog] = []

        for i in 0..<6 {
            let log = makeFoodLog(food: milk, daysAgo: 50 + i)
            foodLogs.append(log)
            if i % 4 != 3 { // 5 of 6 exposures followed by a symptom
                symptomLogs.append(makeSymptomLog([bloating], after: log, delayHours: 3))
            }
        }

        // A clean baseline food, far enough away in time that its 24h
        // window can never overlap milk's.
        let apple = makeFood(name: "Apple", ingredients: ["apple"])
        for i in 0..<6 {
            foodLogs.append(makeFoodLog(food: apple, daysAgo: 10 + i))
        }

        let result = service.analyze(foodLogs: foodLogs, symptomLogs: symptomLogs)

        let milkAssociation = try #require(result.first { $0.ingredient == "milk" })
        #expect(milkAssociation.totalExposures == 6)
        #expect(milkAssociation.symptomAssociatedExposures == 5)
        #expect(milkAssociation.tier > .insufficientData)

        let appleAssociation = try #require(result.first { $0.ingredient == "apple" })
        #expect(appleAssociation.symptomAssociatedExposures == 0)
        #expect(appleAssociation.tier == .insufficientData)
    }

    // MARK: - Excluded ingredients

    @Test("Water is never surfaced as a trigger, even with a strong statistical signal")
    func waterIsAlwaysExcluded() throws {
        let service = IngredientAnalysisService()
        let water = makeFood(name: "Bottled Water", ingredients: ["water"])
        let bloating = makeSymptom("Bloating")
        var foodLogs: [FoodLog] = []
        var symptomLogs: [SymptomLog] = []

        for i in 0..<6 {
            let log = makeFoodLog(food: water, daysAgo: 50 + i)
            foodLogs.append(log)
            symptomLogs.append(makeSymptomLog([bloating], after: log, delayHours: 3))
        }

        let result = service.analyze(foodLogs: foodLogs, symptomLogs: symptomLogs)
        #expect(result.first { $0.ingredient == "water" } == nil)
    }

    // MARK: - No association

    @Test("An ingredient with too few symptom-linked exposures is not flagged")
    func ingredientWithNoAssociationStaysInsufficient() throws {
        let service = IngredientAnalysisService()
        let wheat = makeFood(name: "Bread", ingredients: ["wheat"])
        var foodLogs: [FoodLog] = []
        for i in 0..<8 {
            foodLogs.append(makeFoodLog(food: wheat, daysAgo: i))
        }
        // Only one coincidental symptom in the entire history.
        let headache = makeSymptom("Headache")
        let symptomLogs = [makeSymptomLog([headache], after: foodLogs[0], delayHours: 1)]

        let result = service.analyze(foodLogs: foodLogs, symptomLogs: symptomLogs)
        let wheatAssociation = try #require(result.first { $0.ingredient == "wheat" })
        #expect(wheatAssociation.tier == .insufficientData)
    }

    // MARK: - Time windows

    @Test("Symptoms outside the lookback window are not counted")
    func symptomOutsideWindowIsIgnored() throws {
        let service = IngredientAnalysisService()
        let milk = makeFood(name: "Milk", ingredients: ["milk"])
        let log = makeFoodLog(food: milk, daysAgo: 2)
        let bloating = makeSymptom("Bloating")
        let farSymptomLog = makeSymptomLog([bloating], after: log, delayHours: 30) // > 24h

        let result = service.analyze(foodLogs: [log], symptomLogs: [farSymptomLog])
        let milkAssociation = try #require(result.first { $0.ingredient == "milk" })
        #expect(milkAssociation.symptomAssociatedExposures == 0)
    }

    @Test("Symptoms inside the lookback window are counted and bucketed by onset")
    func symptomInsideWindowIsCounted() throws {
        let service = IngredientAnalysisService()
        let milk = makeFood(name: "Milk", ingredients: ["milk"])
        let log = makeFoodLog(food: milk, daysAgo: 2)
        let bloating = makeSymptom("Bloating")
        let symptomLog = makeSymptomLog([bloating], after: log, delayHours: 4) // within 2-6h window

        let result = service.analyze(foodLogs: [log], symptomLogs: [symptomLog])
        let milkAssociation = try #require(result.first { $0.ingredient == "milk" })
        #expect(milkAssociation.symptomAssociatedExposures == 1)
        #expect(milkAssociation.mostCommonOnsetWindow == .twoToSixHours)
    }

    // MARK: - Different symptoms

    @Test("Different symptoms following the same ingredient are tracked separately")
    func differentSymptomsTrackedSeparately() throws {
        let service = IngredientAnalysisService()
        let milk = makeFood(name: "Milk", ingredients: ["milk"])
        let bloating = makeSymptom("Bloating")
        let nausea = makeSymptom("Nausea")

        var foodLogs: [FoodLog] = []
        var symptomLogs: [SymptomLog] = []
        for i in 0..<3 {
            let log = makeFoodLog(food: milk, daysAgo: i)
            foodLogs.append(log)
            symptomLogs.append(makeSymptomLog([bloating], after: log, delayHours: 2))
        }
        let nauseaLog = makeFoodLog(food: milk, daysAgo: 10)
        foodLogs.append(nauseaLog)
        symptomLogs.append(makeSymptomLog([nausea], after: nauseaLog, delayHours: 2))

        let result = service.analyze(foodLogs: foodLogs, symptomLogs: symptomLogs)
        let milkAssociation = try #require(result.first { $0.ingredient == "milk" })

        let bloatingCount = milkAssociation.associatedSymptoms.first { $0.symptomName == "Bloating" }?.count
        let nauseaCount = milkAssociation.associatedSymptoms.first { $0.symptomName == "Nausea" }?.count
        #expect(bloatingCount == 3)
        #expect(nauseaCount == 1)
    }

    // MARK: - Ingredient variants

    @Test("A specific variant like 'skim milk' pools its exposures with the broader ingredient 'milk'")
    func specificVariantPoolsWithBroaderIngredient() throws {
        let service = IngredientAnalysisService()
        let bloating = makeSymptom("Bloating")
        var foodLogs: [FoodLog] = []
        var symptomLogs: [SymptomLog] = []

        let milk = makeFood(name: "Whole Milk", ingredients: ["milk"])
        for i in 0..<3 {
            let log = makeFoodLog(food: milk, daysAgo: 50 + i)
            foodLogs.append(log)
            symptomLogs.append(makeSymptomLog([bloating], after: log, delayHours: 2))
        }

        let skimMilk = makeFood(name: "Skim Milk", ingredients: ["skim milk"])
        for i in 0..<3 {
            let log = makeFoodLog(food: skimMilk, daysAgo: 70 + i)
            foodLogs.append(log)
            symptomLogs.append(makeSymptomLog([bloating], after: log, delayHours: 2))
        }

        let result = service.analyze(foodLogs: foodLogs, symptomLogs: symptomLogs)

        let milkAssociation = try #require(result.first { $0.ingredient == "milk" })
        #expect(milkAssociation.totalExposures == 6)
        #expect(milkAssociation.symptomAssociatedExposures == 6)

        let skimMilkAssociation = try #require(result.first { $0.ingredient == "skim milk" })
        #expect(skimMilkAssociation.totalExposures == 6)
        #expect(skimMilkAssociation.symptomAssociatedExposures == 6)
    }

    // MARK: - analyzeSymptom

    @Test("analyzeSymptom ranks the ingredient most associated with a chosen symptom first")
    func analyzeSymptomRanksIngredients() throws {
        let service = IngredientAnalysisService()
        let milk = makeFood(name: "Milk", ingredients: ["milk"])
        let bloating = makeSymptom("Bloating")

        var foodLogs: [FoodLog] = []
        var symptomLogs: [SymptomLog] = []
        for i in 0..<5 {
            let log = makeFoodLog(food: milk, daysAgo: 50 + i)
            foodLogs.append(log)
            if i != 4 {
                symptomLogs.append(makeSymptomLog([bloating], after: log, delayHours: 2))
            }
        }

        let apple = makeFood(name: "Apple", ingredients: ["apple"])
        for i in 0..<5 {
            foodLogs.append(makeFoodLog(food: apple, daysAgo: 10 + i))
        }

        let summary = service.analyzeSymptom("Bloating", foodLogs: foodLogs, symptomLogs: symptomLogs)
        #expect(summary.totalOccurrences == 4)
        #expect(summary.topIngredients.first?.ingredient == "milk")
    }
}
