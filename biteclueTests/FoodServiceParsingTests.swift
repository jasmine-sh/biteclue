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
}
