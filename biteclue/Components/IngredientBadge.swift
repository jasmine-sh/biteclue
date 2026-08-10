//
//  IngredientBadge.swift
//  biteclue
//
//  A single ingredient pill. When `tier` is provided and above
//  `.insufficientData`, the ingredient is visually distinguished based on
//  the user's own logged history (never a generic "bad ingredient" list).
//
//  `isKnownSensitivity` is different: it marks an ingredient the user has
//  explicitly told the app they're already sensitive to (Settings > Known
//  Sensitivities), so it gets its own distinct look — separate from the
//  tier colors — since it's a stated fact, not a statistical inference.
//  When both are true, the known-sensitivity styling wins.
//

import SwiftUI

struct IngredientBadge: View {
    let name: String
    var tier: AssociationTier?
    var isKnownSensitivity: Bool = false

    private var isHighlighted: Bool {
        isKnownSensitivity || (tier.map { $0 > .insufficientData } ?? false)
    }

    private var highlightColor: Color {
        isKnownSensitivity ? .purple : (tier?.color ?? .primary)
    }

    var body: some View {
        HStack(spacing: 4) {
            if isKnownSensitivity {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 9))
            }
            Text(name.capitalized)
        }
        .font(.footnote)
        .fontWeight(isHighlighted ? .semibold : .regular)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            Capsule().fill(isHighlighted ? highlightColor.opacity(isKnownSensitivity ? 0.22 : 0.18) : Color(uiColor: .tertiarySystemFill))
        )
        .overlay(
            Capsule().strokeBorder(isHighlighted ? highlightColor : .clear, lineWidth: isKnownSensitivity ? 1.5 : 1)
        )
        .foregroundStyle(isHighlighted ? highlightColor : .primary)
        .accessibilityLabel(accessibilityLabel)
    }

    private var accessibilityLabel: String {
        if isKnownSensitivity { return "\(name), known sensitivity" }
        if isHighlighted { return "\(name), \(tier?.rawValue ?? "")" }
        return name
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 12) {
        HStack {
            IngredientBadge(name: "wheat")
            IngredientBadge(name: "milk", tier: .possibleAssociation)
            IngredientBadge(name: "soy lecithin", tier: .strongerAssociation)
        }
        HStack {
            IngredientBadge(name: "peanuts", isKnownSensitivity: true)
        }
    }
    .padding()
}
