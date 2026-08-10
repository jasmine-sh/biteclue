//
//  FoodCard.swift
//  biteclue
//

import SwiftUI

struct FoodCard: View {
    let foodLog: FoodLog
    var associationLookup: [String: AssociationTier] = [:]
    var knownSensitivities: [KnownSensitivity] = []
    var showsIngredients: Bool = true

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.md) {
            FoodImageView(url: foodLog.food?.imageURL, foodName: foodLog.food?.name ?? "")

            VStack(alignment: .leading, spacing: 4) {
                Text(foodLog.food?.name ?? "Unknown food")
                    .font(.headline)

                if let brand = foodLog.food?.brand, !brand.isEmpty {
                    Text(brand)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Text(AppDateFormat.time.string(from: foodLog.dateEaten))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if showsIngredients, let ingredients = foodLog.food?.normalizedIngredients, !ingredients.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(ingredients, id: \.self) { ingredient in
                                IngredientBadge(
                                    name: ingredient,
                                    tier: associationLookup[ingredient],
                                    isKnownSensitivity: KnownSensitivity.matching(ingredient, in: knownSensitivities)
                                )
                            }
                        }
                    }
                    .padding(.top, 2)
                } else if showsIngredients {
                    Text("No ingredients recorded")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            Spacer(minLength: 0)
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }
}
