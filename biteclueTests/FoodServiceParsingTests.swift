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

    @Test("A leading 'Ingredients:' label is stripped, not treated as its own ingredient")
    func leadingLabelIsStripped() {
        let result = FoodService.parseIngredients(from: "Ingredients: Water, Salt")
        #expect(result == ["water", "salt"])
    }

    @Test("A leading localized label ('Ingrédients :') is also stripped")
    func leadingLocalizedLabelIsStripped() {
        let result = FoodService.parseIngredients(from: "Ingrédients : Eau, Sel")
        #expect(result == ["eau", "sel"])
    }

    @Test("Underscore allergen bold-markup is stripped, not left in the ingredient name")
    func underscoreMarkupIsStripped() {
        let result = FoodService.parseIngredients(from: "Fortified _Wheat_ Flour, _Wheat_ Starch, _Wheat_")
        #expect(result == ["fortified wheat flour", "wheat starch", "wheat"])
    }

    @Test("A literal newline in the source acts as a separator, not part of one long token")
    func newlineActsAsSeparator() {
        let result = FoodService.parseIngredients(from: "Chicken\n\nWater\n\nBreadcrumbs")
        #expect(result == ["chicken", "water", "breadcrumbs"])
    }

    @Test("An inline quantity annotation with a colon is stripped")
    func inlineQuantityWithColonIsStripped() {
        let result = FoodService.parseIngredients(from: "Chicken Breast : 64 %, Water")
        #expect(result == ["chicken breast", "water"])
    }

    @Test("An inline quantity annotation without a colon is stripped")
    func inlineQuantityWithoutColonIsStripped() {
        let result = FoodService.parseIngredients(from: "Breadcrumbs 19 %, Salt")
        #expect(result == ["breadcrumbs", "salt"])
    }

    @Test("French allergy boilerplate is truncated the same as the English markers")
    func frenchBoilerplateIsTruncated() {
        let result = FoodService.parseIngredients(
            from: "Poulet, Eau. Peut contenir des traces de lait. Malgré toute la vigilance apportée."
        )
        #expect(result == ["poulet", "eau"])
    }

    @Test("A realistic messy EU-label ingredient string parses into clean tokens")
    func realisticMessyLabelParsesCleanly() {
        let result = FoodService.parseIngredients(
            from: "Ingrédients :\n\nAiguillettes De Poulet : 64 %\n\nEau, Dextrose De Blé. Peut contenir des traces de lait."
        )
        #expect(result == ["aiguillettes de poulet", "eau", "dextrose de blé"])
    }

    @Test("A category-style colon splits into two separate ingredients")
    func categoryColonSplitsIntoTwoIngredients() {
        let result = FoodService.parseIngredients(from: "Emulsifier: E322, Colour: E160a")
        #expect(result == ["emulsifier", "e322", "colour", "e160a"])
    }

    @Test("A mid-string 'Ingredients:' label discards the product description before it")
    func midStringLabelDiscardsPrecedingDescription() {
        // Mirrors a real Open Food Facts entry where the ingredients_text
        // field contains the product's marketing description followed by
        // a localized "Ingredients:" label introducing the real list.
        let result = FoodService.parseIngredients(
            from: "Peanut Bar Filled With Caramel, Coated In Chocolate Fantasy. Přísady: Peanuts, Sugar, Cocoa Mass"
        )
        #expect(result == ["peanuts", "sugar", "cocoa mass"])
        #expect(!result.contains("peanut bar filled with caramel"))
    }
}
