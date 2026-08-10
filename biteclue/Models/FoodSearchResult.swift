//
//  FoodSearchResult.swift
//  biteclue
//
//  Normalized, source-agnostic representation of a food/product returned by
//  `FoodService`, before it is turned into a persisted `Food`. Keeping this
//  separate from `Food` means the SwiftData model never depends directly on
//  any particular API's response shape.
//

import Foundation

struct FoodSearchResult: Identifiable, Hashable {
    var id: String { barcode ?? name + (brand ?? "") }
    let name: String
    let brand: String?
    let barcode: String?
    let ingredientsRawText: String?
    let normalizedIngredients: [String]
    let servingSize: String?
    let servingUnit: String?
    let source: FoodSource
    var imageURL: URL? = nil

    var hasIngredients: Bool { !normalizedIngredients.isEmpty }

    /// Wraps an already-logged `Food` so it can flow through the same
    /// search-result row, ingredient highlighting, and logging UI as a
    /// fresh API result (used for "Recently Logged" quick re-logging).
    init(food: Food) {
        name = food.name
        brand = food.brand
        barcode = food.barcode
        ingredientsRawText = food.ingredientsRawText
        normalizedIngredients = food.normalizedIngredients
        servingSize = food.servingSize
        servingUnit = food.servingUnit
        source = food.source
        imageURL = food.imageURL
    }

    init(
        name: String,
        brand: String?,
        barcode: String?,
        ingredientsRawText: String?,
        normalizedIngredients: [String],
        servingSize: String?,
        servingUnit: String?,
        source: FoodSource,
        imageURL: URL? = nil
    ) {
        self.name = name
        self.brand = brand
        self.barcode = barcode
        self.ingredientsRawText = ingredientsRawText
        self.normalizedIngredients = normalizedIngredients
        self.servingSize = servingSize
        self.servingUnit = servingUnit
        self.source = source
        self.imageURL = imageURL
    }

    func makeFood() -> Food {
        Food(
            name: name,
            brand: brand,
            barcode: barcode,
            ingredientsRawText: ingredientsRawText,
            normalizedIngredients: normalizedIngredients,
            servingSize: servingSize,
            servingUnit: servingUnit,
            source: source,
            imageURLString: imageURL?.absoluteString
        )
    }
}
