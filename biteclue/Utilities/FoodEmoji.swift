//
//  FoodEmoji.swift
//  biteclue
//
//  Best-effort emoji for a food name, purely cosmetic (timeline flavor).
//  Falls back to a generic plate icon when nothing matches.
//

import Foundation

enum FoodEmoji {
    private static let keywordMap: [(keywords: [String], emoji: String)] = [
        (["yogurt", "yoghurt"], "🥣"),
        (["pizza"], "🍕"),
        (["pasta", "spaghetti", "noodle"], "🍝"),
        (["oatmeal", "porridge", "granola", "cereal"], "🥣"),
        (["ice cream", "gelato"], "🍨"),
        (["sandwich", "toast", "bread"], "🥪"),
        (["salad"], "🥗"),
        (["egg"], "🥚"),
        (["apple"], "🍎"),
        (["banana"], "🍌"),
        (["chicken"], "🍗"),
        (["burger"], "🍔"),
        (["cheese"], "🧀"),
        (["milk"], "🥛"),
        (["coffee"], "☕️"),
        (["cookie"], "🍪"),
        (["chocolate"], "🍫"),
        (["rice"], "🍚"),
        (["taco", "burrito"], "🌮"),
        (["soup"], "🍲"),
        (["fish", "salmon"], "🐟"),
        (["fruit"], "🍇"),
    ]

    static func emoji(for foodName: String) -> String {
        let lowered = foodName.lowercased()
        for entry in keywordMap where entry.keywords.contains(where: { lowered.contains($0) }) {
            return entry.emoji
        }
        return "🍽️"
    }
}
