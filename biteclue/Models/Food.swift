//
//  Food.swift
//  biteclue
//
//  Represents a distinct food/product a user can log. A single Food may be
//  eaten many times, so eating instances live separately in `FoodLog`.
//

import Foundation
import SwiftData

enum FoodSource: String, Codable, CaseIterable {
    case openFoodFacts
    case manualEntry
    case sampleData

    var displayName: String {
        switch self {
        case .openFoodFacts: return "Open Food Facts"
        case .manualEntry: return "Manually entered"
        case .sampleData: return "Sample data"
        }
    }
}

@Model
final class Food {
    var id: UUID = UUID()
    var name: String = ""
    var brand: String?
    var barcode: String?

    /// Ingredients exactly as reported by the source (comma separated, free text).
    var ingredientsRawText: String?

    /// Cleaned, lowercased, deduplicated ingredient tokens used for analysis.
    var normalizedIngredients: [String] = []

    var servingSize: String?
    var servingUnit: String?

    /// Product photo URL, when the source provided one (e.g. Open Food
    /// Facts). Manually entered foods and products without a photo simply
    /// have none — views fall back to a generic icon in that case.
    var imageURLString: String?
    var imageURL: URL? {
        imageURLString.flatMap(URL.init)
    }

    private var sourceRawValue: String = FoodSource.manualEntry.rawValue
    var source: FoodSource {
        get { FoodSource(rawValue: sourceRawValue) ?? .manualEntry }
        set { sourceRawValue = newValue.rawValue }
    }

    var notes: String?
    var dateAdded: Date = Date()

    @Relationship(deleteRule: .cascade, inverse: \FoodLog.food)
    var logs: [FoodLog]? = []

    init(
        id: UUID = UUID(),
        name: String,
        brand: String? = nil,
        barcode: String? = nil,
        ingredientsRawText: String? = nil,
        normalizedIngredients: [String] = [],
        servingSize: String? = nil,
        servingUnit: String? = nil,
        source: FoodSource = .manualEntry,
        notes: String? = nil,
        dateAdded: Date = Date(),
        imageURLString: String? = nil
    ) {
        self.id = id
        self.name = name
        self.brand = brand
        self.barcode = barcode
        self.ingredientsRawText = ingredientsRawText
        self.normalizedIngredients = normalizedIngredients
        self.servingSize = servingSize
        self.servingUnit = servingUnit
        self.sourceRawValue = source.rawValue
        self.notes = notes
        self.dateAdded = dateAdded
        self.imageURLString = imageURLString
    }

    var hasIngredients: Bool { !normalizedIngredients.isEmpty }

    var displaySubtitle: String? {
        brand
    }
}
