//
//  TextMatching.swift
//  biteclue
//
//  Shared word-boundary-aware substring matching, used wherever a
//  user-entered or catalog term needs to be checked against an ingredient
//  name. Plain `contains` is too permissive here — e.g. "pea" is a
//  substring of "peanuts", and "egg" is a substring of "eggplant", but
//  neither pair should be treated as the same ingredient.
//

import Foundation

enum TextMatching {
    /// Whether `needle` appears in `haystack` as a whole word, not just as a
    /// raw character substring — so "pea" doesn't match "peanuts" and "egg"
    /// doesn't match "eggplant". A simple trailing "s"/"es" is still
    /// allowed after the needle (so "peanut" still matches the more common
    /// plural "peanuts", and "tomato" matches "tomatoes"), since that's a
    /// very common, low-risk case to miss otherwise.
    static func containsWholeWord(haystack: String, needle: String) -> Bool {
        guard !haystack.isEmpty, !needle.isEmpty else { return false }
        let escaped = NSRegularExpression.escapedPattern(for: needle)
        let pattern = "\\b\(escaped)(?:s|es)?\\b"
        return haystack.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// Whether `a` and `b` match each other as whole words in either
    /// direction (e.g. a broad user term like "milk" matching a specific
    /// ingredient like "powdered milk", or vice versa).
    static func matchesEitherDirection(_ a: String, _ b: String) -> Bool {
        if a == b { return true }
        return containsWholeWord(haystack: a, needle: b) || containsWholeWord(haystack: b, needle: a)
    }
}
