//
//  DietPreference.swift
//  biteclue
//
//  Lets the user mark that they're trying to follow a particular diet
//  (dairy-free, low FODMAP, etc.), so scanned/searched products can be
//  checked against it. `DietType` is the app's built-in catalog of common
//  diets and a starter list of ingredient keywords each one commonly
//  excludes; `DietPreference` is the persisted record of which ones the
//  user has turned on.
//
//  The keyword lists are a general starting point, not a certified or
//  medically-reviewed rule set — copy that surfaces them always hedges
//  accordingly ("appears to fit", "based on common ingredients").
//

import Foundation
import SwiftData

enum DietType: String, CaseIterable, Identifiable, Codable {
    case dairyFree = "Dairy-Free"
    case glutenFree = "Gluten-Free"
    case vegan = "Vegan"
    case vegetarian = "Vegetarian"
    case lowFODMAP = "Low FODMAP"
    case nutFree = "Nut-Free"
    case soyFree = "Soy-Free"
    case eggFree = "Egg-Free"
    case lowSugar = "Low Sugar"
    case keto = "Keto / Low-Carb"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .dairyFree: return "cup.and.saucer.fill"
        case .glutenFree: return "circle.slash"
        case .vegan: return "leaf.fill"
        case .vegetarian: return "carrot.fill"
        case .lowFODMAP: return "scale.3d"
        case .nutFree: return "allergens"
        case .soyFree: return "leaf.circle"
        case .eggFree: return "oval.portrait"
        case .lowSugar: return "cube.fill"
        case .keto: return "flame.fill"
        }
    }

    /// Ingredient keywords (matched as substrings against normalized
    /// ingredients) that would make a product likely not fit this diet.
    /// Deliberately a broad starter list rather than an exhaustive or
    /// certified one — the UI always frames results as "appears to fit"
    /// rather than a guarantee.
    var excludedIngredientKeywords: [String] {
        switch self {
        case .dairyFree:
            return ["milk", "cream", "butter", "cheese", "whey", "casein", "lactose", "yogurt", "yoghurt", "buttermilk", "ghee", "curd"]
        case .glutenFree:
            return ["wheat", "barley", "rye", "malt", "gluten", "semolina", "spelt", "farro", "durum", "triticale", "couscous"]
        case .vegan:
            return ["milk", "cream", "butter", "cheese", "whey", "casein", "lactose", "yogurt", "yoghurt", "egg", "honey", "gelatin", "meat", "chicken", "beef", "pork", "fish", "anchovy", "shellfish", "lard", "carmine"]
        case .vegetarian:
            return ["gelatin", "meat", "chicken", "beef", "pork", "fish", "anchovy", "shellfish", "lard", "rennet"]
        case .lowFODMAP:
            return ["garlic", "onion", "wheat", "rye", "barley", "honey", "high fructose corn syrup", "milk", "cream", "yogurt", "yoghurt", "apple", "pear", "mango", "beans", "lentils", "chickpeas", "inulin", "chicory root"]
        case .nutFree:
            return ["almond", "cashew", "walnut", "pecan", "pistachio", "hazelnut", "macadamia", "peanut", "nut"]
        case .soyFree:
            return ["soy", "soya", "edamame", "tofu"]
        case .eggFree:
            return ["egg", "albumin", "mayonnaise"]
        case .lowSugar:
            return ["sugar", "corn syrup", "dextrose", "fructose", "sucrose", "glucose", "honey", "maltose", "cane sugar"]
        case .keto:
            return ["sugar", "wheat", "rice", "corn syrup", "potato", "corn starch", "maltodextrin", "dextrose"]
        }
    }

    func checkFit(against ingredients: [String]) -> DietFitResult {
        let matched = ingredients.filter { ingredient in
            excludedIngredientKeywords.contains {
                TextMatching.containsWholeWord(haystack: ingredient, needle: $0)
            }
        }
        return DietFitResult(dietType: self, fits: matched.isEmpty, matchedIngredients: matched)
    }
}

/// Result of checking one diet against a product's ingredient list.
struct DietFitResult: Identifiable, Hashable {
    var id: String { dietType.id }
    let dietType: DietType
    let fits: Bool
    let matchedIngredients: [String]
}

/// A diet the user has told BiteClue they're trying to follow.
@Model
final class DietPreference {
    var id: UUID = UUID()

    private var dietTypeRawValue: String = DietType.dairyFree.rawValue
    var dietType: DietType {
        get { DietType(rawValue: dietTypeRawValue) ?? .dairyFree }
        set { dietTypeRawValue = newValue.rawValue }
    }

    var dateAdded: Date = Date()

    init(id: UUID = UUID(), dietType: DietType, dateAdded: Date = Date()) {
        self.id = id
        self.dietTypeRawValue = dietType.rawValue
        self.dateAdded = dateAdded
    }
}
