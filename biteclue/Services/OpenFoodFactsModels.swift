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
    /// Generic product name in whatever language the contributor submitted
    /// it — used only as a last-resort fallback when neither the user's
    /// preferred language nor English has a translation on file.
    let productName: String?
    let productNameEn: String?
    let productNameEs: String?
    let productNameFr: String?
    let productNameDe: String?
    let productNameIt: String?
    let productNamePt: String?
    let productNameNl: String?
    let productNamePl: String?
    let productNameCs: String?
    let brands: String?
    /// Generic ingredient text in whatever language the contributor
    /// submitted it — used only as a last-resort fallback when neither the
    /// user's preferred language nor English has a translation on file.
    let ingredientsText: String?
    let ingredientsTextEn: String?
    let ingredientsTextEs: String?
    let ingredientsTextFr: String?
    let ingredientsTextDe: String?
    let ingredientsTextIt: String?
    let ingredientsTextPt: String?
    let ingredientsTextNl: String?
    let ingredientsTextPl: String?
    let ingredientsTextCs: String?
    let servingSize: String?
    let quantity: String?
    let imageFrontThumbUrl: String?
    let imageUrl: String?

    init(
        code: String? = nil,
        productName: String? = nil,
        productNameEn: String? = nil,
        productNameEs: String? = nil,
        productNameFr: String? = nil,
        productNameDe: String? = nil,
        productNameIt: String? = nil,
        productNamePt: String? = nil,
        productNameNl: String? = nil,
        productNamePl: String? = nil,
        productNameCs: String? = nil,
        brands: String? = nil,
        ingredientsText: String? = nil,
        ingredientsTextEn: String? = nil,
        ingredientsTextEs: String? = nil,
        ingredientsTextFr: String? = nil,
        ingredientsTextDe: String? = nil,
        ingredientsTextIt: String? = nil,
        ingredientsTextPt: String? = nil,
        ingredientsTextNl: String? = nil,
        ingredientsTextPl: String? = nil,
        ingredientsTextCs: String? = nil,
        servingSize: String? = nil,
        quantity: String? = nil,
        imageFrontThumbUrl: String? = nil,
        imageUrl: String? = nil
    ) {
        self.code = code
        self.productName = productName
        self.productNameEn = productNameEn
        self.productNameEs = productNameEs
        self.productNameFr = productNameFr
        self.productNameDe = productNameDe
        self.productNameIt = productNameIt
        self.productNamePt = productNamePt
        self.productNameNl = productNameNl
        self.productNamePl = productNamePl
        self.productNameCs = productNameCs
        self.brands = brands
        self.ingredientsText = ingredientsText
        self.ingredientsTextEn = ingredientsTextEn
        self.ingredientsTextEs = ingredientsTextEs
        self.ingredientsTextFr = ingredientsTextFr
        self.ingredientsTextDe = ingredientsTextDe
        self.ingredientsTextIt = ingredientsTextIt
        self.ingredientsTextPt = ingredientsTextPt
        self.ingredientsTextNl = ingredientsTextNl
        self.ingredientsTextPl = ingredientsTextPl
        self.ingredientsTextCs = ingredientsTextCs
        self.servingSize = servingSize
        self.quantity = quantity
        self.imageFrontThumbUrl = imageFrontThumbUrl
        self.imageUrl = imageUrl
    }

    /// The product name for a specific language, if Open Food Facts has a
    /// translation on file for this product.
    func productName(for language: AppLanguage) -> String? {
        switch language {
        case .english: return productNameEn
        case .spanish: return productNameEs
        case .french: return productNameFr
        case .german: return productNameDe
        case .italian: return productNameIt
        case .portuguese: return productNamePt
        case .dutch: return productNameNl
        case .polish: return productNamePl
        case .czech: return productNameCs
        }
    }

    /// The ingredient text for a specific language, if Open Food Facts has
    /// a translation on file for this product.
    func ingredientsText(for language: AppLanguage) -> String? {
        switch language {
        case .english: return ingredientsTextEn
        case .spanish: return ingredientsTextEs
        case .french: return ingredientsTextFr
        case .german: return ingredientsTextDe
        case .italian: return ingredientsTextIt
        case .portuguese: return ingredientsTextPt
        case .dutch: return ingredientsTextNl
        case .polish: return ingredientsTextPl
        case .czech: return ingredientsTextCs
        }
    }
}
