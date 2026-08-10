//
//  AssociationBadge.swift
//  biteclue
//
//  Communicates an ingredient's association tier without ever asserting
//  medical certainty — language stays "possible association", never
//  "causes" or "allergy".
//

import SwiftUI

struct AssociationBadge: View {
    let tier: AssociationTier
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(tier.color)
                .frame(width: 8, height: 8)
            Text(tier.rawValue)
                .font(compact ? .caption : .subheadline)
                .fontWeight(.medium)
        }
        .padding(.horizontal, compact ? 8 : 12)
        .padding(.vertical, compact ? 4 : 6)
        .background(
            Capsule().fill(tier.color.opacity(0.15))
        )
        .foregroundStyle(tier.color == .yellow ? .primary : tier.color)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(tier.rawValue) association")
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 12) {
        ForEach(AssociationTier.allCases, id: \.self) { tier in
            AssociationBadge(tier: tier)
        }
    }
    .padding()
}
