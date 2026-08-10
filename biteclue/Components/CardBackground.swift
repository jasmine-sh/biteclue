//
//  CardBackground.swift
//  biteclue
//
//  Consistent rounded-card styling reused across Home, History, and
//  Insights.
//

import SwiftUI

struct CardBackground: ViewModifier {
    var padding: CGFloat = Theme.Spacing.md

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .fill(Color(uiColor: .secondarySystemGroupedBackground))
            )
    }
}

extension View {
    func cardStyle(padding: CGFloat = Theme.Spacing.md) -> some View {
        modifier(CardBackground(padding: padding))
    }
}
