//
//  UITestSupport.swift
//  biteclue
//
//  Lets UI tests run against canned data instead of the live Open Food
//  Facts API — faster, deterministic, and doesn't hammer a public
//  third-party service every test run. Only active when the app is
//  launched with `-UITestMockFoodService`, which nothing in normal use
//  ever passes.
//

import Foundation

enum UITestSupport {
    static var isMockingFoodService: Bool {
        ProcessInfo.processInfo.arguments.contains("-UITestMockFoodService")
    }
}

struct MockFoodService: FoodServicing {
    func searchFoods(query: String) async throws -> [FoodSearchResult] {
        [
            FoodSearchResult(
                name: "Mock Greek Yogurt",
                brand: "TestBrand",
                barcode: "0000000000001",
                ingredientsRawText: "Milk, Live Cultures",
                normalizedIngredients: ["milk", "live cultures"],
                servingSize: "1 cup",
                servingUnit: nil,
                source: .openFoodFacts
            )
        ]
    }

    func getFoodByBarcode(_ barcode: String) async throws -> FoodSearchResult? {
        FoodSearchResult(
            name: "Mock Product",
            brand: "TestBrand",
            barcode: barcode,
            ingredientsRawText: "Water, Sugar",
            normalizedIngredients: ["water", "sugar"],
            servingSize: "1 serving",
            servingUnit: nil,
            source: .openFoodFacts
        )
    }
}
