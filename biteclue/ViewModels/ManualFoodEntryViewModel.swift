//
//  ManualFoodEntryViewModel.swift
//  biteclue
//

import Foundation

@MainActor
@Observable
final class ManualFoodEntryViewModel {
    var name = ""
    var brand = ""
    var ingredientsText = ""
    var servingSize = ""
    var notes = ""
    var dateEaten = Date()

    private(set) var errorMessage: String?

    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    @discardableResult
    func save(persistence: PersistenceService) -> Bool {
        guard isValid else { return false }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBrand = brand.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedServing = servingSize.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        let food = Food(
            name: trimmedName,
            brand: trimmedBrand.isEmpty ? nil : trimmedBrand,
            ingredientsRawText: ingredientsText.isEmpty ? nil : ingredientsText,
            normalizedIngredients: FoodService.parseIngredients(from: ingredientsText),
            servingSize: trimmedServing.isEmpty ? nil : trimmedServing,
            source: .manualEntry,
            notes: trimmedNotes.isEmpty ? nil : trimmedNotes
        )

        do {
            try persistence.saveFood(food)
            try persistence.logFood(food, dateEaten: dateEaten, servingAmount: trimmedServing.isEmpty ? nil : trimmedServing)
            return true
        } catch {
            errorMessage = "Couldn't save this food. Please try again."
            return false
        }
    }
}
