//
//  DietPreferenceTests.swift
//  biteclueTests
//
//  Persistence-related diet preference tests live in
//  PersistenceServiceTests.swift instead of here, so every SwiftData test
//  shares one `.serialized` suite (see the note there for why).
//

import Testing
@testable import biteclue

@Suite("DietType fit checking")
struct DietTypeFitTests {

    @Test("A product with none of the excluded ingredients fits the diet")
    func fitsWhenNoExcludedIngredients() {
        let result = DietType.dairyFree.checkFit(against: ["water", "sugar", "cocoa"])
        #expect(result.fits)
        #expect(result.matchedIngredients.isEmpty)
    }

    @Test("A product containing an excluded ingredient does not fit")
    func doesNotFitWhenExcludedIngredientPresent() {
        let result = DietType.dairyFree.checkFit(against: ["water", "sugar", "milk"])
        #expect(!result.fits)
        #expect(result.matchedIngredients == ["milk"])
    }

    @Test("A substring match still flags the ingredient (e.g. powdered milk)")
    func substringMatchIsFlagged() {
        let result = DietType.dairyFree.checkFit(against: ["powdered milk", "sugar"])
        #expect(!result.fits)
        #expect(result.matchedIngredients == ["powdered milk"])
    }

    @Test("Different diets flag different ingredients for the same product")
    func differentDietsFlagDifferentIngredients() {
        let ingredients = ["wheat", "milk", "sugar"]
        let glutenFree = DietType.glutenFree.checkFit(against: ingredients)
        let dairyFree = DietType.dairyFree.checkFit(against: ingredients)
        let vegan = DietType.vegan.checkFit(against: ingredients)

        #expect(!glutenFree.fits && glutenFree.matchedIngredients == ["wheat"])
        #expect(!dairyFree.fits && dairyFree.matchedIngredients == ["milk"])
        #expect(!vegan.fits && Set(vegan.matchedIngredients) == ["milk"])
    }

    @Test("An empty ingredient list trivially fits every diet")
    func emptyIngredientsFitsTrivially() {
        let result = DietType.vegan.checkFit(against: [])
        #expect(result.fits)
    }

    @Test("Eggplant is not flagged as containing egg")
    func eggplantIsNotFlaggedAsEgg() {
        let result = DietType.eggFree.checkFit(against: ["eggplant", "olive oil"])
        #expect(result.fits)
        #expect(result.matchedIngredients.isEmpty)
    }

    @Test("Peanuts are still correctly flagged for a nut-free diet")
    func peanutsAreFlaggedForNutFree() {
        // The generic "nut" keyword doesn't match "peanuts" as a whole word
        // ("pea-nuts" has no word boundary before "nuts"), but the explicit
        // "peanut" keyword does, via the allowed plural "s" suffix.
        let result = DietType.nutFree.checkFit(against: ["peanuts", "water"])
        #expect(!result.fits)
        #expect(result.matchedIngredients == ["peanuts"])
    }
}
