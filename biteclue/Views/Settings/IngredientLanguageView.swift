//
//  IngredientLanguageView.swift
//  biteclue
//
//  Lets the user pick which language BiteClue should prefer for ingredient
//  text from Open Food Facts. Defaults to English.
//

import SwiftUI

struct IngredientLanguageView: View {
    @AppStorage(AppLanguage.storageKey) private var selectedRawValue = AppLanguage.english.rawValue

    private var selected: AppLanguage {
        AppLanguage(rawValue: selectedRawValue) ?? .english
    }

    var body: some View {
        List {
            Section {
                ForEach(AppLanguage.allCases) { language in
                    Button {
                        selectedRawValue = language.rawValue
                    } label: {
                        HStack {
                            Text(language.displayName)
                                .foregroundStyle(.primary)
                            Spacer()
                            if language == selected {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.tint)
                                    .fontWeight(.semibold)
                            }
                        }
                    }
                }
            } footer: {
                Text("BiteClue will prefer ingredient lists in this language when you scan or search foods, ranking matching results first and falling back to English — or whatever language is available — when a translation isn't on file.")
            }
        }
        .navigationTitle("Ingredient Language")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { IngredientLanguageView() }
}
