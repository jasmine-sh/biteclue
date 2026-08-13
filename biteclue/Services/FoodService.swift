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

    /// Fields requested from Open Food Facts. Ingredient text and product
    /// name are both requested for every supported language (not just the
    /// user's current pick) so search results can be ranked and displayed by
    /// preferred-language availability without a second round trip if the
    /// preference changes later.
    private static var requestedFields: String {
        let ingredientFields = AppLanguage.allCases.map { "ingredients_text_\($0.rawValue)" }.joined(separator: ",")
        let nameFields = AppLanguage.allCases.map { "product_name_\($0.rawValue)" }.joined(separator: ",")
        return "code,product_name,\(nameFields),brands,ingredients_text,\(ingredientFields),serving_size,quantity,image_front_thumb_url,image_url"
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
            URLQueryItem(name: "fields", value: Self.requestedFields),
        ]

        guard let url = components.url else { throw NetworkError.invalidURL }

        let response = try await network.fetchJSON(OFFSearchResponse.self, from: url)
        let products = response.products ?? []
        let preferredLanguage = AppLanguage.current

        // Products with a name in the user's preferred language are ranked
        // above ones without, without disturbing Open Food Facts' own
        // relevance ordering otherwise (a stable sort).
        return products
            .compactMap { product -> (result: FoodSearchResult, hasPreferredLanguage: Bool)? in
                guard let result = Self.normalizeFood(from: product, source: .openFoodFacts, preferredLanguage: preferredLanguage) else {
                    return nil
                }
                let hasPreferred = !(product.productName(for: preferredLanguage)?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
                return (result, hasPreferred)
            }
            .sorted { $0.hasPreferredLanguage && !$1.hasPreferredLanguage }
            .map(\.result)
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
            URLQueryItem(name: "fields", value: Self.requestedFields),
        ]

        guard let url = components.url else { throw NetworkError.invalidURL }

        let response = try await network.fetchJSON(OFFProductResponse.self, from: url)
        guard response.status == 1, let product = response.product else { return nil }
        return Self.normalizeFood(from: product, source: .openFoodFacts, preferredLanguage: AppLanguage.current)
    }

    // MARK: - Normalization

    /// Converts a raw API product into the app's source-agnostic representation.
    /// Returns nil when the product has no usable name — everything else is optional.
    static func normalizeFood(from product: OFFProduct, source: FoodSource, preferredLanguage: AppLanguage = .current) -> FoodSearchResult? {
        // Contributors can submit the generic product_name in any language.
        // Prefer the user's chosen language, then English, then fall back to
        // whatever generic name is on file — a translation simply may not
        // exist for this product.
        guard let rawName = [
            product.productName(for: preferredLanguage),
            product.productNameEn,
            product.productName,
        ]
        .compactMap({ $0?.trimmingCharacters(in: .whitespacesAndNewlines) })
        .first(where: { !$0.isEmpty }) else { return nil }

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
        // language. Prefer the user's chosen language, then English, then
        // fall back to whatever generic text is on file — a translation
        // simply may not exist for this product.
        let ingredientsRawText = [
            product.ingredientsText(for: preferredLanguage),
            product.ingredientsTextEn,
            product.ingredientsText,
        ]
        .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
        .first { !$0.isEmpty }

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
        // English
        "allergy advice", "allergen advice", "may contain", "for allergens",
        "storage instructions", "suitable for vegetarians", "suitable for vegans",
        "best before", "produced in a factory",
        // Common EU-label equivalents — Open Food Facts ingredient text is
        // often in a language other than English with no translation on
        // file, so these boilerplate markers need their own entries rather
        // than relying on the English ones matching.
        "peut contenir", "traces éventuelles", "fabriqué dans un atelier", "conditionné dans un atelier",
        "kann spuren von", "puede contener trazas de", "può contenere tracce di",
    ]

    /// "Ingredients:" style labels some contributors leave attached to the
    /// ingredients field itself, sometimes at the very start ("Ingrédients
    /// : Milk, Sugar"), sometimes mid-string after a product description
    /// ("Peanut bar with caramel. Přísady: Peanuts, Sugar") — everything up
    /// to and including whichever of these appears earliest is dropped,
    /// since it's a label/description, not an ingredient.
    private static let ingredientsLabelMarkers = [
        "ingredients", "ingrédients", "ingredientes", "zutaten", "ingredienti",
        "přísady", "ingrediënten", "składniki",
    ]

    /// Splits a free-text ingredient list into normalized, deduplicated tokens.
    ///
    /// Real-world ingredient text pulled from a crowd-sourced database is
    /// often messy, so this handles:
    /// - Missing/empty text → empty array.
    /// - HTML entities left un-decoded in the source (`&quot;`, `&amp;`, …).
    /// - An "Ingredients:" style label some contributors leave attached to
    ///   the field itself, wherever it appears — at the very start
    ///   ("Ingrédients : Milk, Sugar") or mid-string after a product
    ///   description ("Peanut bar with caramel. Přísady: Peanuts, Sugar").
    ///   Everything up to and including the label is dropped rather than
    ///   treated as ingredients.
    /// - Underscores Open Food Facts uses as bold-markup around allergens,
    ///   e.g. "Fortified _Wheat_ Flour" — stripped rather than left in.
    /// - Trailing boilerplate appended to the field itself (see
    ///   `boilerplateMarkers`) rather than kept separate.
    /// - Inline quantity annotations like "Chicken : 64 %" or "Panure 19 %"
    ///   — the percentage is dropped rather than fused onto the ingredient
    ///   name or left as a stray trailing fragment.
    /// - Sub-ingredients in parentheses *or* square brackets, e.g.
    ///   "Chocolate (Sugar, Cocoa Butter)" or "Emulsifier [E322]" — both the
    ///   top-level and nested ingredients are extracted, since brackets in
    ///   ingredient lists usually clarify composition rather than being
    ///   purely decorative. Any bracket left unmatched after that (malformed
    ///   source data) is treated as a separator rather than left to fuse
    ///   unrelated ingredients into one token.
    /// - Semicolon-, colon-, and newline-separated lists (e.g. "Emulsifier:
    ///   E322" becomes two ingredients, not one fused token), and periods
    ///   used as a separator instead of a comma — but not periods inside a
    ///   number like "30.5%".
    /// - Case differences and surrounding punctuation are normalized away so
    ///   "Milk" and "milk." are treated as the same ingredient.
    /// - Pure numbers/percentages left over from bracket breakdowns
    ///   (e.g. "(30%)") are discarded rather than treated as ingredients.
    static func parseIngredients(from rawText: String?) -> [String] {
        guard let rawText, !rawText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return []
        }

        var text = decodeHTMLEntities(rawText)
        text = text.replacingOccurrences(of: "_", with: "")
        // Boilerplate is truncated first: some disclaimers legitimately
        // contain the word "ingredients" mid-sentence (e.g. "see
        // ingredients in bold"), which would otherwise be mistaken for the
        // start of a new ingredients label and wipe out the real list that
        // came before it.
        text = truncateAtBoilerplate(text)
        text = stripIngredientsLabel(text)
        text = stripInlineQuantities(text)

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

    /// Splits on commas, semicolons, colons, and newlines always, and on
    /// periods that aren't part of a number (so "30.5%" survives intact).
    /// Some ingredient lists use ";" as their primary separator, some use a
    /// colon to attach a category to a specific substance ("Emulsifier:
    /// E322", "Colour: E160a" → two separate ingredients rather than one
    /// fused token), some have a stray literal newline where a comma
    /// belongs (which would otherwise render as one badge wrapping across
    /// multiple lines), and messy source text sometimes uses "." where a
    /// comma belongs.
    private static func splitTopLevel(_ text: String) -> [String] {
        var value = text.replacingOccurrences(of: ";", with: ",")
        value = value.replacingOccurrences(of: ":", with: ",")
        value = value.replacingOccurrences(of: #"[\r\n]+"#, with: ",", options: .regularExpression)
        value = value.replacingOccurrences(
            of: #"(?<!\d)\.(?!\d)"#,
            with: ",",
            options: .regularExpression
        )
        return value.split(separator: ",").map(String.init)
    }

    /// Strips an "Ingredients:" style label some contributors leave
    /// attached to the ingredients text itself, wherever it appears —
    /// everything up to and including the earliest match is dropped, along
    /// with a following colon/dash and whitespace, since that text is a
    /// label or product description, not an ingredient. Handles both a
    /// label at the very start ("Ingrédients : Milk, Sugar") and one
    /// appearing mid-string after a product description ("Peanut bar with
    /// caramel. Přísady: Peanuts, Sugar").
    private static func stripIngredientsLabel(_ text: String) -> String {
        var earliestRange: Range<String.Index>?
        for marker in ingredientsLabelMarkers {
            guard let range = text.range(of: marker, options: .caseInsensitive) else { continue }
            if earliestRange == nil || range.lowerBound < earliestRange!.lowerBound {
                earliestRange = range
            }
        }
        guard let range = earliestRange else { return text }

        var remainder = text[range.upperBound...]
        while let first = remainder.first, first == ":" || first == "-" || first.isWhitespace {
            remainder = remainder.dropFirst()
        }
        return String(remainder)
    }

    /// Removes inline quantity annotations like " : 64 %" or " 19 %" that
    /// some EU-style labels attach directly to an ingredient name, so
    /// "Chicken : 64 %" becomes "Chicken" instead of fusing the percentage
    /// onto the name or leaving it as a stray trailing fragment.
    private static func stripInlineQuantities(_ text: String) -> String {
        text.replacingOccurrences(
            of: #"\s*:?\s*\d+(?:[.,]\d+)?\s*%"#,
            with: "",
            options: .regularExpression
        )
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
