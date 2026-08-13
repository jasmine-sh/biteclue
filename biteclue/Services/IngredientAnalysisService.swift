//
//  IngredientAnalysisService.swift
//  biteclue
//
//  The core pattern-detection engine. Compares foods followed by symptoms
//  against foods that were NOT followed by symptoms, ingredient by
//  ingredient, and produces a transparent, explainable "association" for
//  each one — never a diagnosis.
//
//  METHODOLOGY
//  ------------
//  For a given ingredient, we look at every logged food that contained it
//  ("exposures") and check whether any symptom was logged within a lookback
//  window after eating (default 24h, matching the widest configured
//  `AnalysisTimeWindow`). We compare the resulting "symptom rate" against
//  the symptom rate for meals that did NOT contain the ingredient (the
//  "baseline"). The gap between those two rates — not the raw exposure
//  count — is what drives the association score, so an ingredient that's
//  merely eaten often (and thus often coincides with an unrelated symptom)
//  doesn't automatically look suspicious.
//
//  This is intentionally a simple, explainable "risk difference" style
//  statistic rather than a black-box model. It does NOT establish
//  causation, and it does NOT account for ingredients that always appear
//  together (co-occurrence) — see the confounding-ingredients note surfaced
//  in the UI. Both are documented, explainable limitations that a future
//  version can improve on (e.g. controlling for co-occurring ingredients,
//  per-symptom time-window modeling, elimination/reintroduction tracking)
//  without needing to change how the UI consumes `IngredientAssociation`.
//
//  An ingredient is only ever surfaced as a tier above `.insufficientData`
//  once it has cleared minimum sample-size thresholds — a single bad
//  afternoon is never enough to accuse an ingredient.
//

import Foundation

struct IngredientAnalysisService {

    struct Configuration {
        /// Minimum number of times an ingredient must have been eaten before
        /// we'll say anything about it at all.
        var minimumExposuresForAnyTier: Int = 3
        /// Minimum number of those exposures that must have been followed by
        /// a symptom before we'll say anything about it at all. Guards
        /// against one-off coincidences.
        var minimumSymptomExposuresForAnyTier: Int = 2

        var minimumSymptomExposuresForPossible: Int = 3
        var minimumExposuresForStronger: Int = 5
        var minimumSymptomExposuresForStronger: Int = 4

        var worthWatchingScoreThreshold: Double = 0.15
        var possibleAssociationScoreThreshold: Double = 0.30
        var strongerAssociationScoreThreshold: Double = 0.45

        /// How long after eating a symptom is still considered potentially related.
        var lookbackWindow: TimeInterval = AnalysisTimeWindow.maxLookback

        static let `default` = Configuration()
    }

    let configuration: Configuration

    init(configuration: Configuration = .default) {
        self.configuration = configuration
    }

    /// One logged meal, reduced to just what the analysis needs: which
    /// normalized ingredients it contained, and which symptoms (if any)
    /// followed within the lookback window.
    private struct FoodExposure {
        let ingredients: Set<String>
        let symptomNames: [String]
        let onsetWindow: AnalysisTimeWindow?
        var hadSymptoms: Bool { !symptomNames.isEmpty }
    }

    // MARK: - Public API

    /// Ingredients that are never surfaced as a possible trigger, even if
    /// they clear every statistical threshold. Water appears in a huge
    /// share of packaged foods and carries no plausible mechanism for the
    /// symptoms this app tracks, so treating it as a "trigger" would just
    /// be noise reflecting how often it's an ingredient at all, not any
    /// meaningful pattern.
    static let excludedIngredients: Set<String> = ["water"]

    /// Analyzes the user's full history and returns one association per
    /// ingredient that has ever appeared in a logged food, sorted with the
    /// most notable (highest tier, then highest score) first.
    func analyze(foodLogs: [FoodLog], symptomLogs: [SymptomLog]) -> [IngredientAssociation] {
        let exposures = buildExposures(foodLogs: foodLogs, symptomLogs: symptomLogs)
        guard !exposures.isEmpty else { return [] }

        let allIngredients = Set(exposures.flatMap { $0.ingredients })
            .subtracting(Self.excludedIngredients)
        let associations = allIngredients.map { ingredient in
            analyzeIngredient(ingredient, exposures: exposures)
        }

        return associations.sorted { lhs, rhs in
            if lhs.tier != rhs.tier { return lhs.tier > rhs.tier }
            if lhs.associationScore != rhs.associationScore { return lhs.associationScore > rhs.associationScore }
            return lhs.totalExposures > rhs.totalExposures
        }
    }

    /// Analyzes a single symptom: which ingredients most often preceded it.
    func analyzeSymptom(_ symptomName: String, foodLogs: [FoodLog], symptomLogs: [SymptomLog]) -> SymptomAssociationSummary {
        let matchingLogs = symptomLogs.filter { log in
            (log.symptoms ?? []).contains { $0.name.caseInsensitiveCompare(symptomName) == .orderedSame }
        }
        let allAssociations = analyze(foodLogs: foodLogs, symptomLogs: symptomLogs)
        let relevant = allAssociations
            .filter { association in
                association.associatedSymptoms.contains { $0.symptomName.caseInsensitiveCompare(symptomName) == .orderedSame }
            }
            .filter { $0.tier > .insufficientData }

        return SymptomAssociationSummary(
            symptomName: symptomName,
            totalOccurrences: matchingLogs.count,
            topIngredients: relevant
        )
    }

    /// Computes the full association for a single ingredient given a
    /// precomputed exposure list. Exposed separately from `analyze()` so the
    /// scoring logic for one ingredient can be tested and reasoned about in
    /// isolation.
    private func analyzeIngredient(_ ingredient: String, exposures: [FoodExposure]) -> IngredientAssociation {
        // A whole-word match rather than exact equality, so a specific
        // variant like "skim milk" or "powdered milk" counts as an exposure
        // to "milk" (and vice versa) instead of being tracked as an
        // unrelated ingredient with its own, individually-insufficient
        // sample size.
        let with = exposures.filter { exposure in
            exposure.ingredients.contains { TextMatching.matchesEitherDirection($0, ingredient) }
        }
        let without = exposures.filter { exposure in
            !exposure.ingredients.contains { TextMatching.matchesEitherDirection($0, ingredient) }
        }

        let totalExposures = with.count
        let symptomExposures = with.filter(\.hadSymptoms).count
        let baselineExposures = without.count
        let baselineSymptomExposures = without.filter(\.hadSymptoms).count

        let score = Self.calculateAssociationScore(
            exposures: totalExposures,
            symptomExposures: symptomExposures,
            baselineExposures: baselineExposures,
            baselineSymptomExposures: baselineSymptomExposures
        )

        let confidence = Self.confidenceLevel(exposures: totalExposures)
        let tier = tier(exposures: totalExposures, symptomExposures: symptomExposures, score: score)

        var symptomCounts: [String: Int] = [:]
        for exposure in with where exposure.hadSymptoms {
            for name in Set(exposure.symptomNames) {
                symptomCounts[name, default: 0] += 1
            }
        }
        let associatedSymptoms = symptomCounts
            .map { SymptomFrequency(symptomName: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }

        var windowCounts: [AnalysisTimeWindow: Int] = [:]
        for exposure in with {
            if let window = exposure.onsetWindow {
                windowCounts[window, default: 0] += 1
            }
        }
        let mostCommonWindow = windowCounts.max { $0.value < $1.value }?.key

        return IngredientAssociation(
            ingredient: ingredient,
            totalExposures: totalExposures,
            symptomAssociatedExposures: symptomExposures,
            baselineExposures: baselineExposures,
            baselineSymptomExposures: baselineSymptomExposures,
            associationScore: score,
            tier: tier,
            confidence: confidence,
            associatedSymptoms: associatedSymptoms,
            mostCommonOnsetWindow: mostCommonWindow
        )
    }

    // MARK: - Scoring

    /// Risk-difference style score in 0...1: how much more often a symptom
    /// followed meals containing this ingredient than meals that didn't.
    /// 0 means no difference from baseline (or not enough data to tell);
    /// values approaching 1 mean symptoms followed this ingredient far more
    /// often than they followed everything else. Negative differences
    /// (ingredient associated with *fewer* symptoms than baseline) are
    /// clamped to 0 since this engine only surfaces positive associations.
    static func calculateAssociationScore(
        exposures: Int,
        symptomExposures: Int,
        baselineExposures: Int,
        baselineSymptomExposures: Int
    ) -> Double {
        guard exposures > 0 else { return 0 }
        let rateWithIngredient = Double(symptomExposures) / Double(exposures)
        let rateWithoutIngredient = baselineExposures > 0
            ? Double(baselineSymptomExposures) / Double(baselineExposures)
            : 0
        let difference = rateWithIngredient - rateWithoutIngredient
        return max(0, min(1, difference))
    }

    /// Sample-size-driven confidence. This is deliberately conservative:
    /// even a high score from only 2-3 exposures is labeled "low" confidence
    /// because a handful of coincidences can produce a large apparent gap.
    static func confidenceLevel(exposures: Int) -> ConfidenceLevel {
        switch exposures {
        case ..<3: return .low
        case 3..<7: return .medium
        default: return .high
        }
    }

    private func tier(exposures: Int, symptomExposures: Int, score: Double) -> AssociationTier {
        guard exposures >= configuration.minimumExposuresForAnyTier,
              symptomExposures >= configuration.minimumSymptomExposuresForAnyTier else {
            return .insufficientData
        }

        if exposures >= configuration.minimumExposuresForStronger,
           symptomExposures >= configuration.minimumSymptomExposuresForStronger,
           score >= configuration.strongerAssociationScoreThreshold {
            return .strongerAssociation
        }

        if symptomExposures >= configuration.minimumSymptomExposuresForPossible,
           score >= configuration.possibleAssociationScoreThreshold {
            return .possibleAssociation
        }

        if score >= configuration.worthWatchingScoreThreshold {
            return .worthWatching
        }

        return .insufficientData
    }

    // MARK: - Exposure building

    private func buildExposures(foodLogs: [FoodLog], symptomLogs: [SymptomLog]) -> [FoodExposure] {
        let sortedSymptomLogs = symptomLogs.sorted { $0.dateStarted < $1.dateStarted }

        return foodLogs.compactMap { foodLog -> FoodExposure? in
            guard let food = foodLog.food else { return nil }
            let ingredients = Set(food.normalizedIngredients)
            guard !ingredients.isEmpty else { return nil }

            let related = sortedSymptomLogs.filter { symptomLog in
                let interval = symptomLog.dateStarted.timeIntervalSince(foodLog.dateEaten)
                return interval >= 0 && interval <= configuration.lookbackWindow
            }

            let symptomNames = related.flatMap { ($0.symptoms ?? []).map(\.name) }
            let earliestInterval = related
                .map { $0.dateStarted.timeIntervalSince(foodLog.dateEaten) }
                .min()
            let onsetWindow = earliestInterval.flatMap(AnalysisTimeWindow.window(for:))

            return FoodExposure(ingredients: ingredients, symptomNames: symptomNames, onsetWindow: onsetWindow)
        }
    }
}
