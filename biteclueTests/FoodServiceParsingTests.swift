//
//  FoodServiceParsingTests.swift
//  biteclueTests
//

import Testing
@testable import biteclue

@Suite("FoodService ingredient parsing")
struct FoodServiceParsingTests {

    @Test("A normal comma-separated ingredient list parses cleanly")
    func normalList() {
        let result = FoodService.parseIngredients(from: "Milk, Sugar, Cocoa, Vanilla Extract")
        #expect(result == ["milk", "sugar", "cocoa", "vanilla extract"])
    }

    @Test("A missing ingredient list returns an empty array")
    func missingList() {
        #expect(FoodService.parseIngredients(from: nil) == [])
        #expect(FoodService.parseIngredients(from: "") == [])
        #expect(FoodService.parseIngredients(from: "   ") == [])
    }

    @Test("Duplicate ingredients are deduplicated")
    func duplicateIngredients() {
        let result = FoodService.parseIngredients(from: "Milk, Sugar, Milk, Sugar")
        #expect(result == ["milk", "sugar"])
    }

    @Test("Case differences are normalized to the same ingredient")
    func caseDifferences() {
        let result = FoodService.parseIngredients(from: "MILK, milk, Milk")
        #expect(result == ["milk"])
    }

    @Test("Parenthetical sub-ingredients are extracted alongside top-level ones")
    func parentheticalIngredients() {
        let result = FoodService.parseIngredients(from: "Chocolate (Sugar, Cocoa Butter), Soy Lecithin")
        #expect(result.contains("chocolate"))
        #expect(result.contains("sugar"))
        #expect(result.contains("cocoa butter"))
        #expect(result.contains("soy lecithin"))
    }

    @Test("Pure numbers and percentages left over from parentheses are discarded")
    func numericLeftoversAreDiscarded() {
        let result = FoodService.parseIngredients(from: "Palm Oil (30%), Cocoa (25%)")
        #expect(result == ["palm oil", "cocoa"])
    }

    @Test("Trailing punctuation is trimmed away")
    func trailingPunctuation() {
        let result = FoodService.parseIngredients(from: "Water, Salt.")
        #expect(result == ["water", "salt"])
    }

    @Test("Un-decoded HTML entities in the source are decoded before splitting")
    func htmlEntitiesAreDecoded() {
        // A stray decoded quote left dangling by the source shouldn't stop
        // the following period from acting as a separator.
        let result = FoodService.parseIngredients(from: "Sugar&quot;. Dextrose")
        #expect(result == ["sugar", "dextrose"])
    }

    @Test("A decoded ampersand is kept as part of a compound ingredient name")
    func decodedAmpersandIsNotTreatedAsASeparator() {
        let result = FoodService.parseIngredients(from: "Salt &amp; Vinegar Seasoning, Sugar")
        #expect(result == ["salt & vinegar seasoning", "sugar"])
    }

    @Test("Square-bracket sub-ingredients are extracted like parentheses")
    func squareBracketIngredients() {
        let result = FoodService.parseIngredients(from: "Emulsifier [E322 (Soya)], Salt")
        #expect(result.contains("emulsifier"))
        #expect(result.contains("e322"))
        #expect(result.contains("soya"))
        #expect(result.contains("salt"))
    }

    @Test("Trailing allergy-advice boilerplate is dropped, not treated as ingredients")
    func boilerplateIsTruncated() {
        let result = FoodService.parseIngredients(
            from: "Peanuts, Sugar, Salt. Allergy Advice: For Allergens, See Ingredients In Bold."
        )
        #expect(result == ["peanuts", "sugar", "salt"])
    }

    @Test("Semicolon-separated ingredient lists are split correctly")
    func semicolonSeparatedList() {
        let result = FoodService.parseIngredients(from: "Peanuts; Sugar; Hydrogenated Vegetable Oil")
        #expect(result == ["peanuts", "sugar", "hydrogenated vegetable oil"])
    }

    @Test("A decimal percentage inside parentheses is not split on its period")
    func decimalPercentageSurvives() {
        let result = FoodService.parseIngredients(from: "Cocoa (30.5%), Sugar")
        #expect(result.contains("cocoa"))
        #expect(result.contains("sugar"))
        #expect(!result.contains { $0.contains("30") })
    }

    @Test("An unmatched bracket from malformed source text is treated as a separator")
    func unmatchedBracketBecomesSeparator() {
        // Missing the closing paren — shouldn't fuse into one garbage token.
        let result = FoodService.parseIngredients(from: "Peanut Butter Creme (Peanuts, Sugar")
        #expect(result.contains("peanut butter creme"))
        #expect(result.contains("peanuts"))
        #expect(result.contains("sugar"))
        #expect(!result.contains { $0.contains("(") })
    }

    @Test("A leading 'and' left over from splitting is stripped")
    func leadingAndIsStripped() {
        let result = FoodService.parseIngredients(from: "Soya Beans, And Sugar")
        #expect(result == ["soya beans", "sugar"])
    }
}
