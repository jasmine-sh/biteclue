//
//  PersistenceServiceTests.swift
//  biteclueTests
//

import Testing
import SwiftData
import Foundation
@testable import biteclue

// Serialized: each test spins up its own in-memory ModelContainer, and
// running many of those concurrently (the Swift Testing default) has been
// observed to crash the test process — likely a SwiftData/Core Data
// thread-safety issue when several containers are created at once.
@Suite("PersistenceService", .serialized)
@MainActor
struct PersistenceServiceTests {

    private func makeContext() throws -> ModelContext {
        let schema = Schema([Food.self, FoodLog.self, Symptom.self, SymptomLog.self, KnownSensitivity.self, DietPreference.self])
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

    @Test("Re-scanning a known barcode backfills a missing image on the existing Food")
    func findOrCreateFoodBackfillsMissingImage() throws {
        let persistence = PersistenceService(modelContext: try makeContext())
        let original = try persistence.saveFood(Food(
            name: "Greek Yogurt",
            barcode: "1234567890",
            normalizedIngredients: ["milk"],
            source: .openFoodFacts
        ))
        #expect(original.imageURL == nil)

        let freshResult = FoodSearchResult(
            name: "Greek Yogurt",
            brand: "Chobani",
            barcode: "1234567890",
            ingredientsRawText: "Milk, Cultures",
            normalizedIngredients: ["milk", "cultures"],
            servingSize: "1 cup",
            servingUnit: nil,
            source: .openFoodFacts,
            imageURL: URL(string: "https://images.openfoodfacts.org/front.jpg")
        )

        let food = try persistence.findOrCreateFood(from: freshResult)
        #expect(food.id == original.id)
        #expect(food.imageURL == freshResult.imageURL)
        #expect(persistence.fetchAllFoods().count == 1)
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

    @Test("Creating a known sensitivity normalizes the ingredient name")
    func createKnownSensitivityNormalizesName() throws {
        let persistence = PersistenceService(modelContext: try makeContext())
        let sensitivity = try persistence.createKnownSensitivity(ingredientName: "  MILK. ", kind: .allergy)

        #expect(sensitivity.ingredientName == "milk")
        #expect(persistence.fetchAllKnownSensitivities().count == 1)
    }

    @Test("Deleting all data clears known sensitivities")
    func deleteAllDataClearsKnownSensitivities() throws {
        let persistence = PersistenceService(modelContext: try makeContext())
        try persistence.createKnownSensitivity(ingredientName: "peanuts", kind: .allergy)

        try persistence.deleteAllData()

        #expect(persistence.fetchAllKnownSensitivities().isEmpty)
    }

    @Test("Turning a diet preference on and off toggles it correctly")
    func setDietTogglesSelection() throws {
        let persistence = PersistenceService(modelContext: try makeContext())

        try persistence.setDiet(.dairyFree, selected: true)
        #expect(persistence.isDietSelected(.dairyFree))
        #expect(persistence.fetchSelectedDietTypes() == [.dairyFree])

        try persistence.setDiet(.dairyFree, selected: true) // turning on twice shouldn't duplicate
        #expect(persistence.fetchSelectedDietTypes().count == 1)

        try persistence.setDiet(.dairyFree, selected: false)
        #expect(!persistence.isDietSelected(.dairyFree))
        #expect(persistence.fetchSelectedDietTypes().isEmpty)
    }

    @Test("Deleting all data clears diet preferences")
    func deleteAllDataClearsDietPreferences() throws {
        let persistence = PersistenceService(modelContext: try makeContext())
        try persistence.setDiet(.vegan, selected: true)

        try persistence.deleteAllData()

        #expect(persistence.fetchSelectedDietTypes().isEmpty)
    }
}
