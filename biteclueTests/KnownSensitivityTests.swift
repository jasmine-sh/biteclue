//
//  KnownSensitivityTests.swift
//  biteclueTests
//
//  Persistence-related known-sensitivity tests live in
//  PersistenceServiceTests.swift instead of here, so every SwiftData test
//  shares one `.serialized` suite — see the note there for why.
//

import Testing
@testable import biteclue

@Suite("KnownSensitivity matching")
struct KnownSensitivityMatchingTests {

    @Test("An exact ingredient match is detected")
    func exactMatch() {
        let sensitivity = KnownSensitivity(ingredientName: "milk", kind: .allergy)
        #expect(sensitivity.matches(ingredient: "milk"))
    }

    @Test("A broader sensitivity term matches a more specific ingredient")
    func broaderTermMatchesSpecificIngredient() {
        // User enters "milk"; product lists "powdered milk".
        let sensitivity = KnownSensitivity(ingredientName: "milk", kind: .intolerance)
        #expect(sensitivity.matches(ingredient: "powdered milk"))
    }

    @Test("A specific sensitivity term matches a broader ingredient listing")
    func specificTermMatchesBroaderIngredient() {
        // User enters "soy lecithin"; product just lists "soy".
        let sensitivity = KnownSensitivity(ingredientName: "soy lecithin", kind: .sensitivity)
        #expect(sensitivity.matches(ingredient: "soy"))
    }

    @Test("Unrelated ingredients do not match")
    func unrelatedIngredientsDoNotMatch() {
        let sensitivity = KnownSensitivity(ingredientName: "peanuts", kind: .allergy)
        #expect(!sensitivity.matches(ingredient: "wheat"))
    }

    @Test("A short ingredient that's a raw substring of a sensitivity does not falsely match")
    func rawSubstringDoesNotFalselyMatch() {
        // "pea" is a character substring of "peanuts" but a completely
        // different food — must not be flagged as the same ingredient.
        let sensitivity = KnownSensitivity(ingredientName: "peanuts", kind: .allergy)
        #expect(!sensitivity.matches(ingredient: "pea"))
        #expect(!sensitivity.matches(ingredient: "peas"))
    }

    @Test("A short sensitivity that's a raw substring of an ingredient does not falsely match")
    func reverseRawSubstringDoesNotFalselyMatch() {
        // "egg" is a character substring of "eggplant" but eggplant
        // contains no actual egg.
        let sensitivity = KnownSensitivity(ingredientName: "egg", kind: .allergy)
        #expect(!sensitivity.matches(ingredient: "eggplant"))
        #expect(sensitivity.matches(ingredient: "egg"))
        #expect(sensitivity.matches(ingredient: "egg whites"))
    }

    @Test("matching(_:in:) checks across a list of sensitivities")
    func matchingAcrossList() {
        let sensitivities = [
            KnownSensitivity(ingredientName: "peanuts", kind: .allergy),
            KnownSensitivity(ingredientName: "milk", kind: .intolerance),
        ]
        #expect(KnownSensitivity.matching("milk", in: sensitivities))
        #expect(!KnownSensitivity.matching("wheat", in: sensitivities))
    }
}
