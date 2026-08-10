//
//  Theme.swift
//  biteclue
//
//  Small shared design tokens so views don't hardcode spacing/radii.
//

import SwiftUI

enum Theme {
    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
    }

    enum Radius {
        static let card: CGFloat = 20
        static let control: CGFloat = 14
        static let pill: CGFloat = 100
    }
}

extension AssociationTier {
    var color: Color {
        switch self {
        case .insufficientData: return .secondary
        case .worthWatching: return .yellow
        case .possibleAssociation: return .orange
        case .strongerAssociation: return .red
        }
    }

    var indicatorEmoji: String {
        switch self {
        case .insufficientData: return "⚪️"
        case .worthWatching: return "🟡"
        case .possibleAssociation: return "🟠"
        case .strongerAssociation: return "🔴"
        }
    }
}

extension SymptomSeverity {
    var color: Color {
        switch self {
        case .mild: return .yellow
        case .moderate: return .orange
        case .severe: return .red
        case .veryServere: return .purple
        }
    }

    var emoji: String {
        switch self {
        case .mild: return "😐"
        case .moderate: return "😣"
        case .severe: return "😖"
        case .veryServere: return "🤒"
        }
    }
}
