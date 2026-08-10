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
    /// English-specific ingredient text, when Open Food Facts has one.
    /// Contributors can submit ingredient lists in any language, so the
    /// generic `ingredientsText` is sometimes not in English — this is
    /// preferred when present.
    let ingredientsTextEn: String?
    let servingSize: String?
    let quantity: String?
    let imageFrontThumbUrl: String?
    let imageUrl: String?

    init(
        code: String? = nil,
        productName: String? = nil,
        brands: String? = nil,
        ingredientsText: String? = nil,
        ingredientsTextEn: String? = nil,
        servingSize: String? = nil,
        quantity: String? = nil,
        imageFrontThumbUrl: String? = nil,
        imageUrl: String? = nil
    ) {
        self.code = code
        self.productName = productName
        self.brands = brands
        self.ingredientsText = ingredientsText
        self.ingredientsTextEn = ingredientsTextEn
        self.servingSize = servingSize
        self.quantity = quantity
        self.imageFrontThumbUrl = imageFrontThumbUrl
        self.imageUrl = imageUrl
    }
}
