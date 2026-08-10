//
//  IngredientBadge.swift
//  biteclue
//
//  A single ingredient pill. When `tier` is provided and above
//  `.insufficientData`, the ingredient is visually distinguished based on
//  the user's own logged history (never a generic "bad ingredient" list).
//

import SwiftUI

struct IngredientBadge: View {
    let name: String
    var tier: AssociationTier?

    private var isHighlighted: Bool {
        guard let tier else { return false }
        return tier > .insufficientData
    }

    var body: some View {
        Text(name.capitalized)
            .font(.footnote)
            .fontWeight(isHighlighted ? .semibold : .regular)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule().fill(isHighlighted ? (tier?.color.opacity(0.18) ?? Color.clear) : Color(uiColor: .tertiarySystemFill))
            )
            .overlay(
                Capsule().strokeBorder(isHighlighted ? (tier?.color ?? .clear) : .clear, lineWidth: 1)
            )
            .foregroundStyle(isHighlighted ? (tier?.color ?? .primary) : .primary)
            .accessibilityLabel(isHighlighted ? "\(name), \(tier?.rawValue ?? "")" : name)
    }
}

#Preview {
    HStack {
        IngredientBadge(name: "wheat")
        IngredientBadge(name: "milk", tier: .possibleAssociation)
        IngredientBadge(name: "soy lecithin", tier: .strongerAssociation)
    }
    .padding()
}
