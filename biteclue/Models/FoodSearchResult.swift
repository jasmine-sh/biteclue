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
