//
//  DisclaimerText.swift
//  biteclue
//
//  Centralized copy so the "not a diagnosis" framing stays consistent
//  everywhere it appears (onboarding, settings, insights).
//

import Foundation

enum DisclaimerText {
    static let short = "BiteClue looks for possible associations in your own logged history. It does not diagnose allergies, intolerances, or medical conditions."

    static let full = """
    BiteClue is a personal tracking and pattern-recognition tool. It compares the foods you've logged against the symptoms you've logged, and highlights ingredients that show up more often before your symptoms than they do otherwise.

    This is a statistical pattern based on your own data — not a medical test, allergy panel, or diagnosis. Foods usually contain many ingredients together, so an association doesn't prove that any single ingredient is responsible.

    If you're experiencing persistent or severe symptoms, please talk to a doctor or registered dietitian. BiteClue can help you have a more informed conversation, but it isn't a substitute for medical care.
    """

    static let privacy = """
    Your food and symptom history is sensitive personal information, and BiteClue is built to keep it on your device.

    • All logs are stored locally using SwiftData — nothing is uploaded to BiteClue servers, because there aren't any.
    • Searching for a food or scanning a barcode sends only the search text or barcode number to the public Open Food Facts database — never your symptoms or history.
    • There is no analytics or tracking in this app.
    • You can export or permanently delete all of your data at any time from Settings.
    """
}
