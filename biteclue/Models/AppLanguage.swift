//
//  AppLanguage.swift
//  biteclue
//
//  The user's preferred language for ingredient text from Open Food Facts.
//  Contributors submit ingredient lists in whatever language they used when
//  adding a product, so a product may only have text in French, Czech, etc.
//  with no English translation on file. This lets the user pick a
//  preference (defaulting to English) that FoodService uses both to choose
//  which language variant to display and to rank search results that have
//  a match in that language above ones that don't.
//

import Foundation

enum AppLanguage: String, CaseIterable, Identifiable, Codable {
    case english = "en"
    case spanish = "es"
    case french = "fr"
    case german = "de"
    case italian = "it"
    case portuguese = "pt"
    case dutch = "nl"
    case polish = "pl"
    case czech = "cs"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .english: return "English"
        case .spanish: return "Spanish"
        case .french: return "French"
        case .german: return "German"
        case .italian: return "Italian"
        case .portuguese: return "Portuguese"
        case .dutch: return "Dutch"
        case .polish: return "Polish"
        case .czech: return "Czech"
        }
    }

    static let storageKey = "preferredIngredientLanguage"

    /// Reads/writes the user's choice directly from UserDefaults, so
    /// non-View code (like `FoodService`) can read it without needing
    /// SwiftUI's @AppStorage property wrapper. The Settings screen binds to
    /// the same UserDefaults key via @AppStorage, so both stay in sync.
    static var current: AppLanguage {
        get {
            guard let raw = UserDefaults.standard.string(forKey: storageKey) else { return .english }
            return AppLanguage(rawValue: raw) ?? .english
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: storageKey)
        }
    }
}
