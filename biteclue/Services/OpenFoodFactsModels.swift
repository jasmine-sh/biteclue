//
//  OpenFoodFactsModels.swift
//  biteclue
//
//  Raw response shapes for the Open Food Facts API. Kept private to the
//  Services layer — nothing outside `FoodService` should depend on these.
//  https://world.openfoodfacts.org (no API key required for read access).
//

import Foundation

struct OFFSearchResponse: Decodable {
    let products: [OFFProduct]?
}

struct OFFProductResponse: Decodable {
    let status: Int?
    let product: OFFProduct?
}

struct OFFProduct: Decodable {
    let code: String?
    let productName: String?
    let brands: String?
    let ingredientsText: String?
    let servingSize: String?
    let quantity: String?
}
