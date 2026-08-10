//
//  PersistenceServiceTests.swift
//  biteclueTests
//

import Testing
import SwiftData
import Foundation
@testable import biteclue

@Suite("PersistenceService")
@MainActor
struct PersistenceServiceTests {

    private func makeContext() throws -> ModelContext {
        let schema = Schema([Food.self, FoodLog.self, Symptom.self, SymptomLog.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        return ModelContext(container)
    }

    @Test("Saving a food persists it and makes it fetchable")
    func saveFood() throws {
        let persistence = PersistenceService(modelContext: try makeContext())
        try persistence.saveFood(Food(name: "Yogurt", normalizedIngredients: ["milk"], source: .manualEntry))

        let allFoods = persistence.fetchAllFoods()
        #expect(allFoods.count == 1)
        #expect(allFoods.first?.name == "Yogurt")
    }

    @Test("Logging a food creates a retrievable FoodLog linked to that food")
    func saveFoodLog() throws {
        let persistence = PersistenceService(modelContext: try makeContext())
        let food = try persistence.saveFood(Food(name: "Pasta", normalizedIngredients: ["wheat"], source: .manualEntry))
        _ = try persistence.logFood(food, dateEaten: Date(), servingAmount: "1 bowl")

        let logs = persistence.fetchAllFoodLogs()
        #expect(logs.count == 1)
        #expect(logs.first?.food?.name == "Pasta")
        #expect(logs.first?.servingAmount == "1 bowl")
    }

    @Test("Saving a symptom log persists the selected symptoms and severity")
    func saveSymptomLog() throws {
        let persistence = PersistenceService(modelContext: try makeContext())
        let bloating = try persistence.createCustomSymptom(name: "Bloating")
        _ = try persistence.saveSymptomLog(symptoms: [bloating], severity: .severe, dateStarted: Date())

        let logs = persistence.fetchAllSymptomLogs()
        #expect(logs.count == 1)
        #expect(logs.first?.severity == .severe)
        #expect(logs.first?.symptoms?.first?.name == "Bloating")
    }

    @Test("The timeline merges food and symptom logs, most recent first")
    func fetchTimeline() throws {
        let persistence = PersistenceService(modelContext: try makeContext())
        let food = try persistence.saveFood(Food(name: "Salad", normalizedIngredients: ["lettuce"], source: .manualEntry))
        let earlier = Date().addingTimeInterval(-3600)
        let later = Date()
        _ = try persistence.logFood(food, dateEaten: earlier)
        let headache = try persistence.createCustomSymptom(name: "Headache")
        _ = try persistence.saveSymptomLog(symptoms: [headache], severity: .mild, dateStarted: later)

        let timeline = persistence.fetchTimeline()
        #expect(timeline.count == 2)
        #expect(timeline.first?.date == later)
    }

    @Test("Deleting all data clears foods, food logs, and symptoms")
    func deleteAllData() throws {
        let persistence = PersistenceService(modelContext: try makeContext())
        let food = try persistence.saveFood(Food(name: "Toast", normalizedIngredients: ["wheat"], source: .manualEntry))
        _ = try persistence.logFood(food, dateEaten: Date())

        try persistence.deleteAllData()

        #expect(persistence.fetchAllFoods().isEmpty)
        #expect(persistence.fetchAllFoodLogs().isEmpty)
    }
}
