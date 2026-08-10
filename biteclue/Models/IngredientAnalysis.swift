//
//  IngredientAnalysis.swift
//  biteclue
//
//  Plain (non-persisted) value types that describe the output of
//  `IngredientAnalysisService`. These are recalculated from `FoodLog` and
//  `SymptomLog` history on demand rather than stored, since the underlying
//  logs are the source of truth and the algorithm may change over time.
//

import Foundation

/// A configurable window after eating during which a symptom is considered
/// potentially related to that food. Symptoms outside the widest window are
/// not counted, since association becomes speculative at longer delays.
enum AnalysisTimeWindow: String, CaseIterable, Identifiable {
    case zeroToTwoHours
    case twoToSixHours
    case sixToTwelveHours
    case twelveToTwentyFourHours

    var id: String { rawValue }

    var range: ClosedRange<TimeInterval> {
        switch self {
        case .zeroToTwoHours: return 0...(2 * 3600)
        case .twoToSixHours: return (2 * 3600)...(6 * 3600)
        case .sixToTwelveHours: return (6 * 3600)...(12 * 3600)
        case .twelveToTwentyFourHours: return (12 * 3600)...(24 * 3600)
        }
    }

    var label: String {
        switch self {
        case .zeroToTwoHours: return "0–2 hours"
        case .twoToSixHours: return "2–6 hours"
        case .sixToTwelveHours: return "6–12 hours"
        case .twelveToTwentyFourHours: return "12–24 hours"
        }
    }

    /// The full window considered by the analysis engine (widest range).
    static var maxLookback: TimeInterval { 24 * 3600 }

    static func window(for interval: TimeInterval) -> AnalysisTimeWindow? {
        allCases.first { $0.range.contains(interval) }
    }
}

/// How much weight the engine's conclusion deserves, driven by sample size.
enum ConfidenceLevel: String, Comparable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"

    private var order: Int {
        switch self {
        case .low: return 0
        case .medium: return 1
        case .high: return 2
        }
    }

    static func < (lhs: ConfidenceLevel, rhs: ConfidenceLevel) -> Bool {
        lhs.order < rhs.order
    }
}

/// The headline conclusion shown to the user for a given ingredient.
/// Ordered from least to most notable.
enum AssociationTier: String, Comparable, CaseIterable {
    case insufficientData = "Insufficient data"
    case worthWatching = "Worth watching"
    case possibleAssociation = "Possible association"
    case strongerAssociation = "Stronger association"

    private var order: Int {
        switch self {
        case .insufficientData: return 0
        case .worthWatching: return 1
        case .possibleAssociation: return 2
        case .strongerAssociation: return 3
        }
    }

    static func < (lhs: AssociationTier, rhs: AssociationTier) -> Bool {
        lhs.order < rhs.order
    }

    var shortExplanation: String {
        switch self {
        case .insufficientData:
            return "Not enough logged occurrences yet to say anything meaningful."
        case .worthWatching:
            return "An early pattern, but there isn't enough evidence yet to be confident."
        case .possibleAssociation:
            return "Repeated observations suggest a possible relationship worth attention."
        case .strongerAssociation:
            return "A consistent pattern has appeared across many separate occurrences."
        }
    }

    var tintColorName: String {
        switch self {
        case .insufficientData: return "gray"
        case .worthWatching: return "yellow"
        case .possibleAssociation: return "orange"
        case .strongerAssociation: return "red"
        }
    }
}

/// How often a particular symptom co-occurred with an ingredient exposure.
struct SymptomFrequency: Identifiable, Hashable {
    var id: UUID = UUID()
    let symptomName: String
    let count: Int
}

/// The calculated relationship between one ingredient and the user's
/// symptom history, produced by `IngredientAnalysisService`.
struct IngredientAssociation: Identifiable, Hashable {
    var id: String { ingredient }

    let ingredient: String

    /// Foods containing this ingredient that the user logged eating.
    let totalExposures: Int
    /// Of those, how many were followed by a symptom within the analysis window.
    let symptomAssociatedExposures: Int

    /// Foods eaten that did NOT contain this ingredient, used as a baseline.
    let baselineExposures: Int
    /// Of those, how many were followed by a symptom.
    let baselineSymptomExposures: Int

    /// 0...1 style score describing how much more often symptoms followed
    /// this ingredient compared to the baseline. See
    /// `IngredientAnalysisService.calculateAssociationScore` for the formula.
    let associationScore: Double

    let tier: AssociationTier
    let confidence: ConfidenceLevel
    let associatedSymptoms: [SymptomFrequency]

    /// The onset window (relative to eating) in which symptoms most often began.
    let mostCommonOnsetWindow: AnalysisTimeWindow?

    var exposureRate: Double {
        totalExposures == 0 ? 0 : Double(symptomAssociatedExposures) / Double(totalExposures)
    }

    var summarySentence: String {
        guard let topSymptom = associatedSymptoms.first else {
            return "Appeared in \(symptomAssociatedExposures) of \(totalExposures) logged exposures followed by symptoms."
        }
        return "Associated with \(topSymptom.symptomName.lowercased()) in \(topSymptom.count) of \(totalExposures) recorded exposures."
    }
}

/// Aggregate result for a single symptom: which ingredients most often
/// preceded it, used to power the "browse by symptom" insights view.
struct SymptomAssociationSummary: Identifiable {
    var id: String { symptomName }
    let symptomName: String
    let totalOccurrences: Int
    let topIngredients: [IngredientAssociation]
}
