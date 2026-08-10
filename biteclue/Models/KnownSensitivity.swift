//
//  KnownSensitivity.swift
//  biteclue
//
//  An ingredient the user has told the app they already know they're
//  sensitive to (a diagnosed allergy, intolerance, or anything else they're
//  already aware of). Unlike `IngredientAssociation` — which is inferred
//  from logged history and always hedged as a "possible association" — this
//  is a fact the user asserted themselves, so the app is allowed to state
//  it plainly rather than in statistical language.
//

import Foundation
import SwiftData

enum SensitivityKind: String, Codable, CaseIterable, Identifiable {
    case allergy = "Allergy"
    case intolerance = "Intolerance"
    case sensitivity = "Sensitivity"
    case other = "Other"

    var id: String { rawValue }
}

@Model
final class KnownSensitivity {
    var id: UUID = UUID()
    /// Normalized (lowercase, trimmed) the same way logged-food ingredients
    /// are, so it can be matched against them consistently.
    var ingredientName: String = ""

    private var kindRawValue: String = SensitivityKind.sensitivity.rawValue
    var kind: SensitivityKind {
        get { SensitivityKind(rawValue: kindRawValue) ?? .sensitivity }
        set { kindRawValue = newValue.rawValue }
    }

    var notes: String?
    var dateAdded: Date = Date()

    init(
        id: UUID = UUID(),
        ingredientName: String,
        kind: SensitivityKind = .sensitivity,
        notes: String? = nil,
        dateAdded: Date = Date()
    ) {
        self.id = id
        self.ingredientName = ingredientName
        self.kindRawValue = kind.rawValue
        self.notes = notes
        self.dateAdded = dateAdded
    }
}

extension KnownSensitivity {
    /// Whether a normalized ingredient token from a product's ingredient
    /// list should be treated as matching this sensitivity. Matches whole
    /// words in both directions since a user might enter a broad term
    /// ("dairy") while a label uses a more specific one ("milk"), or the
    /// reverse — this is a simple heuristic, not a synonym dictionary, so it
    /// won't catch every real-world equivalent (e.g. "dairy" alone won't
    /// match "whey" or "casein"). Whole-word matching (rather than raw
    /// substring) avoids false positives like "pea" matching "peanuts", or
    /// "egg" matching "eggplant".
    func matches(ingredient: String) -> Bool {
        TextMatching.matchesEitherDirection(ingredient, ingredientName)
    }

    static func matching(_ ingredient: String, in sensitivities: [KnownSensitivity]) -> Bool {
        sensitivities.contains { $0.matches(ingredient: ingredient) }
    }
}
