//
//  FoodService.swift
//  biteclue
//
//  Sole gateway between the app and the food/product database (Open Food
//  Facts). SwiftUI views and view models never talk to the network or know
//  about the API's response shape directly — everything goes through here
//  and comes back as `FoodSearchResult`.
//

import Foundation

protocol FoodServicing {
    func searchFoods(query: String) async throws -> [FoodSearchResult]
    func getFoodByBarcode(_ barcode: String) async throws -> FoodSearchResult?
}

final class FoodService: FoodServicing {
    private let network: NetworkServicing
    private let baseURL = URL(string: "https://world.openfoodfacts.org")!

    init(network: NetworkServicing = NetworkService()) {
        self.network = network
    }

    // MARK: - Search

    func searchFoods(query: String) async throws -> [FoodSearchResult] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        guard var components = URLComponents(
            url: baseURL.appendingPathComponent("cgi/search.pl"),
            resolvingAgainstBaseURL: false
        ) else { throw NetworkError.invalidURL }

        components.queryItems = [
            URLQueryItem(name: "search_terms", value: trimmed),
            URLQueryItem(name: "search_simple", value: "1"),
            URLQueryItem(name: "action", value: "process"),
            URLQueryItem(name: "json", value: "1"),
            URLQueryItem(name: "page_size", value: "25"),
            URLQueryItem(name: "fields", value: "code,product_name,brands,ingredients_text,ingredients_text_en,serving_size,quantity,image_front_thumb_url,image_url"),
        ]

        guard let url = components.url else { throw NetworkError.invalidURL }

        let response = try await network.fetchJSON(OFFSearchResponse.self, from: url)
        let products = response.products ?? []
        return products.compactMap { Self.normalizeFood(from: $0, source: .openFoodFacts) }
    }

    // MARK: - Barcode lookup

    func getFoodByBarcode(_ barcode: String) async throws -> FoodSearchResult? {
        let trimmed = barcode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw NetworkError.invalidURL }

        guard var components = URLComponents(
            url: baseURL.appendingPathComponent("api/v2/product/\(trimmed).json"),
            resolvingAgainstBaseURL: false
        ) else { throw NetworkError.invalidURL }

        components.queryItems = [
            URLQueryItem(name: "fields", value: "code,product_name,brands,ingredients_text,ingredients_text_en,serving_size,quantity,image_front_thumb_url,image_url"),
        ]

        guard let url = components.url else { throw NetworkError.invalidURL }

        let response = try await network.fetchJSON(OFFProductResponse.self, from: url)
        guard response.status == 1, let product = response.product else { return nil }
        return Self.normalizeFood(from: product, source: .openFoodFacts)
    }

    // MARK: - Normalization

    /// Converts a raw API product into the app's source-agnostic representation.
    /// Returns nil when the product has no usable name — everything else is optional.
    static func normalizeFood(from product: OFFProduct, source: FoodSource) -> FoodSearchResult? {
        guard let rawName = product.productName?.trimmingCharacters(in: .whitespacesAndNewlines),
              !rawName.isEmpty else { return nil }

        let brand = product.brands?
            .split(separator: ",")
            .first
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .flatMap { $0.isEmpty ? nil : $0 }

        // Prefer the small thumbnail (faster to load in lists); fall back to
        // the full-size photo if that's all the product has.
        let imageURLString = product.imageFrontThumbUrl ?? product.imageUrl
        let imageURL = imageURLString.flatMap(URL.init)

        // Contributors can submit the generic ingredients_text in any
        // language; prefer the English-specific field when Open Food Facts
        // has one so ingredient lists aren't shown in, say, Czech.
        let englishText = product.ingredientsTextEn?.trimmingCharacters(in: .whitespacesAndNewlines)
        let ingredientsRawText = (englishText?.isEmpty == false ? englishText : nil) ?? product.ingredientsText

        return FoodSearchResult(
            name: rawName,
            brand: brand,
            barcode: product.code,
            ingredientsRawText: ingredientsRawText,
            normalizedIngredients: parseIngredients(from: ingredientsRawText),
            servingSize: product.servingSize,
            servingUnit: nil,
            source: source,
            imageURL: imageURL
        )
    }

    // MARK: - Ingredient parsing

    /// Boilerplate Open Food Facts sometimes appends directly onto the
    /// ingredients field itself (allergy advice, storage instructions, etc.)
    /// instead of keeping it in a separate field. Everything from the first
    /// match onward is dropped rather than treated as ingredients.
    private static let boilerplateMarkers = [
        "allergy advice", "allergen advice", "may contain", "for allergens",
        "storage instructions", "suitable for vegetarians", "suitable for vegans",
        "best before", "produced in a factory",
    ]

    /// Splits a free-text ingredient list into normalized, deduplicated tokens.
    ///
    /// Real-world ingredient text pulled from a crowd-sourced database is
    /// often messy, so this handles:
    /// - Missing/empty text → empty array.
    /// - HTML entities left un-decoded in the source (`&quot;`, `&amp;`, …).
    /// - Trailing boilerplate appended to the field itself (see
    ///   `boilerplateMarkers`) rather than kept separate.
    /// - Sub-ingredients in parentheses *or* square brackets, e.g.
    ///   "Chocolate (Sugar, Cocoa Butter)" or "Emulsifier [E322]" — both the
    ///   top-level and nested ingredients are extracted, since brackets in
    ///   ingredient lists usually clarify composition rather than being
    ///   purely decorative. Any bracket left unmatched after that (malformed
    ///   source data) is treated as a separator rather than left to fuse
    ///   unrelated ingredients into one token.
    /// - Semicolon-separated lists, and periods used as a separator instead
    ///   of a comma — but not periods inside a number like "30.5%".
    /// - Case differences and surrounding punctuation are normalized away so
    ///   "Milk" and "milk." are treated as the same ingredient.
    /// - Pure numbers/percentages left over from bracket breakdowns
    ///   (e.g. "(30%)") are discarded rather than treated as ingredients.
    static func parseIngredients(from rawText: String?) -> [String] {
        guard let rawText, !rawText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return []
        }

        var text = decodeHTMLEntities(rawText)
        text = truncateAtBoilerplate(text)

        var extractedTokens: [String] = []

        // Repeatedly peel off innermost bracketed groups — round parens and
        // square brackets are both used by different sources to clarify
        // sub-ingredients — so nested groups are fully unwrapped.
        while let range = text.range(of: #"[(\[]([^()\[\]]*)[)\]]"#, options: .regularExpression) {
            let group = text[range]
            let inner = group.dropFirst().dropLast()
            extractedTokens.append(contentsOf: splitTopLevel(String(inner)))
            text.removeSubrange(range)
        }

        // Anything left over is, by definition, an unmatched bracket from
        // malformed source text — treat it as a separator.
        for stray in ["(", ")", "[", "]"] {
            text = text.replacingOccurrences(of: stray, with: ",")
        }

        let topLevelTokens = splitTopLevel(text)
        let allTokens = topLevelTokens + extractedTokens

        var seen = Set<String>()
        var result: [String] = []
        for token in allTokens {
            let normalized = normalize(token)
            guard !normalized.isEmpty else { continue }
            guard normalized.rangeOfCharacter(from: .letters) != nil else { continue }
            if !seen.contains(normalized) {
                seen.insert(normalized)
                result.append(normalized)
            }
        }
        return result
    }

    /// Splits on commas and semicolons always, and on periods that aren't
    /// part of a number (so "30.5%" survives intact) — some ingredient
    /// lists use ";" as their primary separator, and messy source text
    /// sometimes uses "." where a comma belongs.
    private static func splitTopLevel(_ text: String) -> [String] {
        var value = text.replacingOccurrences(of: ";", with: ",")
        value = value.replacingOccurrences(
            of: #"(?<!\d)\.(?!\d)"#,
            with: ",",
            options: .regularExpression
        )
        return value.split(separator: ",").map(String.init)
    }

    /// Decodes the handful of HTML entities that show up un-decoded in some
    /// Open Food Facts contributions (e.g. `Sugar&quot;` instead of a
    /// literal `"`).
    private static func decodeHTMLEntities(_ text: String) -> String {
        var value = text
        let entities: [(String, String)] = [
            ("&quot;", "\""), ("&#34;", "\""),
            ("&apos;", "'"), ("&#39;", "'"),
            ("&lt;", "<"), ("&gt;", ">"),
            ("&nbsp;", " "),
            ("&amp;", "&"), // decoded last so a literal "&amp;quot;" isn't mis-expanded
        ]
        for (entity, replacement) in entities {
            value = value.replacingOccurrences(of: entity, with: replacement, options: .caseInsensitive)
        }
        return value
    }

    private static func truncateAtBoilerplate(_ text: String) -> String {
        var result = text
        for marker in boilerplateMarkers {
            if let range = result.range(of: marker, options: .caseInsensitive) {
                result = String(result[result.startIndex..<range.lowerBound])
            }
        }
        return result
    }

    /// Lowercases, trims whitespace/punctuation, and collapses internal
    /// whitespace so equivalent ingredient names compare equal.
    static func normalize(_ token: String) -> String {
        var value = token.trimmingCharacters(in: .whitespacesAndNewlines)
        value = value.trimmingCharacters(in: CharacterSet(charactersIn: ".*;:\"'(){}[]—-"))
        value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        value = value.lowercased()
        if value.hasPrefix("and ") {
            value = String(value.dropFirst(4))
        }
        while value.contains("  ") {
            value = value.replacingOccurrences(of: "  ", with: " ")
        }
        return value
    }
}
