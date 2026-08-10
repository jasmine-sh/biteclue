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
            URLQueryItem(name: "fields", value: "code,product_name,brands,ingredients_text,serving_size,quantity,image_front_thumb_url,image_url"),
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
            URLQueryItem(name: "fields", value: "code,product_name,brands,ingredients_text,serving_size,quantity,image_front_thumb_url,image_url"),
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

        return FoodSearchResult(
            name: rawName,
            brand: brand,
            barcode: product.code,
            ingredientsRawText: product.ingredientsText,
            normalizedIngredients: parseIngredients(from: product.ingredientsText),
            servingSize: product.servingSize,
            servingUnit: nil,
            source: source,
            imageURL: imageURL
        )
    }

    // MARK: - Ingredient parsing

    /// Splits a free-text ingredient list into normalized, deduplicated tokens.
    ///
    /// Handles:
    /// - Missing/empty text → empty array.
    /// - Parenthetical sub-ingredients, e.g. "Chocolate (Sugar, Cocoa Butter)" →
    ///   both the top-level and nested ingredients are extracted, since
    ///   parentheses in ingredient lists usually clarify composition rather
    ///   than being purely decorative.
    /// - Case differences and surrounding punctuation are normalized away so
    ///   "Milk" and "milk." are treated as the same ingredient.
    /// - Pure numbers/percentages left over from parenthetical breakdowns
    ///   (e.g. "(30%)") are discarded rather than treated as ingredients.
    static func parseIngredients(from rawText: String?) -> [String] {
        guard let rawText, !rawText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return []
        }

        var text = rawText
        var extractedTokens: [String] = []

        // Repeatedly peel off innermost parenthetical groups so nested
        // parens (rare, but present in some listings) are fully unwrapped.
        while let range = text.range(of: #"\(([^()]*)\)"#, options: .regularExpression) {
            let withParens = text[range]
            let inner = withParens.dropFirst().dropLast()
            extractedTokens.append(contentsOf: inner.split(separator: ",").map(String.init))
            text.removeSubrange(range)
        }

        let topLevelTokens = text.split(separator: ",").map(String.init)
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

    /// Lowercases, trims whitespace/punctuation, and collapses internal
    /// whitespace so equivalent ingredient names compare equal.
    static func normalize(_ token: String) -> String {
        var value = token.trimmingCharacters(in: .whitespacesAndNewlines)
        value = value.trimmingCharacters(in: CharacterSet(charactersIn: ".*;:"))
        value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        value = value.lowercased()
        while value.contains("  ") {
            value = value.replacingOccurrences(of: "  ", with: " ")
        }
        return value
    }
}
