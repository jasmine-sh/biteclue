//
//  PersistenceService.swift
//  biteclue
//
//  Single point of contact with SwiftData. View models never touch a
//  ModelContext directly — everything goes through here, which keeps
//  persistence logic testable and out of the view layer.
//

import Foundation
import SwiftData

@MainActor
final class PersistenceService {
    let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Default symptoms

    /// Populates the standard symptom list on first launch so users have
    /// something to pick from immediately. Safe to call every launch.
    func seedDefaultSymptomsIfNeeded() {
        let existing = (try? modelContext.fetch(FetchDescriptor<Symptom>())) ?? []
        guard existing.isEmpty else { return }
        for defaultSymptom in DefaultSymptom.allCases {
            let symptom = Symptom(name: defaultSymptom.rawValue, iconName: defaultSymptom.iconName, isCustom: false)
            modelContext.insert(symptom)
        }
        try? modelContext.save()
    }

    // MARK: - Foods

    func findFood(byBarcode barcode: String) -> Food? {
        let descriptor = FetchDescriptor<Food>(predicate: #Predicate { $0.barcode == barcode })
        return try? modelContext.fetch(descriptor).first
    }

    @discardableResult
    func saveFood(_ food: Food) throws -> Food {
        modelContext.insert(food)
        try modelContext.save()
        return food
    }

    /// Reuses an existing `Food` with the same barcode when one exists, so
    /// scanning/searching the same product twice doesn't create duplicate
    /// entries with fragmented logging history.
    @discardableResult
    func findOrCreateFood(from result: FoodSearchResult) throws -> Food {
        if let barcode = result.barcode, let existing = findFood(byBarcode: barcode) {
            backfillMissingFields(on: existing, from: result)
            try modelContext.save()
            return existing
        }
        return try saveFood(result.makeFood())
    }

    /// Fills in fields on an already-persisted `Food` that are currently
    /// empty using a freshly fetched search/scan result — e.g. a product
    /// logged before image support existed, or before Open Food Facts had
    /// a photo/ingredient list for it, will pick those up the next time
    /// it's looked up. Never overwrites data that's already present.
    private func backfillMissingFields(on food: Food, from result: FoodSearchResult) {
        if food.imageURLString == nil, let imageURL = result.imageURL {
            food.imageURLString = imageURL.absoluteString
        }
        if food.ingredientsRawText == nil, let ingredientsRawText = result.ingredientsRawText {
            food.ingredientsRawText = ingredientsRawText
            food.normalizedIngredients = result.normalizedIngredients
        }
        if food.servingSize == nil, let servingSize = result.servingSize {
            food.servingSize = servingSize
        }
    }

    @discardableResult
    func logFood(_ food: Food, dateEaten: Date, servingAmount: String? = nil, notes: String? = nil) throws -> FoodLog {
        let log = FoodLog(food: food, dateEaten: dateEaten, servingAmount: servingAmount, notes: notes)
        modelContext.insert(log)
        try modelContext.save()
        return log
    }

    func fetchAllFoods() -> [Food] {
        (try? modelContext.fetch(FetchDescriptor<Food>(sortBy: [SortDescriptor(\.dateAdded, order: .reverse)]))) ?? []
    }

    func fetchAllFoodLogs() -> [FoodLog] {
        (try? modelContext.fetch(FetchDescriptor<FoodLog>(sortBy: [SortDescriptor(\.dateEaten, order: .reverse)]))) ?? []
    }

    func deleteFoodLog(_ log: FoodLog) throws {
        modelContext.delete(log)
        try modelContext.save()
    }

    // MARK: - Symptoms

    func fetchAllSymptoms() -> [Symptom] {
        (try? modelContext.fetch(FetchDescriptor<Symptom>(sortBy: [SortDescriptor(\.name)]))) ?? []
    }

    @discardableResult
    func createCustomSymptom(name: String, iconName: String = "questionmark.circle") throws -> Symptom {
        let symptom = Symptom(name: name, iconName: iconName, isCustom: true)
        modelContext.insert(symptom)
        try modelContext.save()
        return symptom
    }

    func deleteSymptom(_ symptom: Symptom) throws {
        modelContext.delete(symptom)
        try modelContext.save()
    }

    @discardableResult
    func saveSymptomLog(
        symptoms: [Symptom],
        severity: SymptomSeverity,
        dateStarted: Date,
        notes: String? = nil
    ) throws -> SymptomLog {
        let log = SymptomLog(symptoms: symptoms, severity: severity, dateStarted: dateStarted, notes: notes)
        modelContext.insert(log)
        try modelContext.save()
        return log
    }

    func fetchAllSymptomLogs() -> [SymptomLog] {
        (try? modelContext.fetch(FetchDescriptor<SymptomLog>(sortBy: [SortDescriptor(\.dateStarted, order: .reverse)]))) ?? []
    }

    func deleteSymptomLog(_ log: SymptomLog) throws {
        modelContext.delete(log)
        try modelContext.save()
    }

    // MARK: - Known sensitivities

    func fetchAllKnownSensitivities() -> [KnownSensitivity] {
        (try? modelContext.fetch(FetchDescriptor<KnownSensitivity>(sortBy: [SortDescriptor(\.ingredientName)]))) ?? []
    }

    @discardableResult
    func createKnownSensitivity(ingredientName: String, kind: SensitivityKind, notes: String? = nil) throws -> KnownSensitivity {
        let normalized = FoodService.normalize(ingredientName)
        let sensitivity = KnownSensitivity(ingredientName: normalized, kind: kind, notes: notes)
        modelContext.insert(sensitivity)
        try modelContext.save()
        return sensitivity
    }

    func deleteKnownSensitivity(_ sensitivity: KnownSensitivity) throws {
        modelContext.delete(sensitivity)
        try modelContext.save()
    }

    // MARK: - Diet preferences

    func fetchSelectedDietTypes() -> [DietType] {
        let preferences = (try? modelContext.fetch(FetchDescriptor<DietPreference>())) ?? []
        return preferences.map(\.dietType)
    }

    func isDietSelected(_ dietType: DietType) -> Bool {
        fetchSelectedDietTypes().contains(dietType)
    }

    /// Turns a diet preference on or off. Diets are a fixed catalog
    /// (`DietType`), so this is a toggle rather than free-form create/delete.
    /// The catalog is small (currently 10 entries), so this just fetches
    /// everything and filters in Swift rather than needing a predicate on
    /// the model's private raw-value storage.
    func setDiet(_ dietType: DietType, selected: Bool) throws {
        let allPreferences = (try? modelContext.fetch(FetchDescriptor<DietPreference>())) ?? []
        let existing = allPreferences.first { $0.dietType == dietType }

        if selected {
            guard existing == nil else { return }
            modelContext.insert(DietPreference(dietType: dietType))
        } else if let existing {
            modelContext.delete(existing)
        }
        try modelContext.save()
    }

    // MARK: - Timeline

    func fetchTimeline() -> [TimelineEntry] {
        let foodEntries = fetchAllFoodLogs().map(TimelineEntry.food)
        let symptomEntries = fetchAllSymptomLogs().map(TimelineEntry.symptom)
        return (foodEntries + symptomEntries).sorted { $0.date > $1.date }
    }

    // MARK: - Data management

    func deleteAllData() throws {
        try modelContext.delete(model: SymptomLog.self)
        try modelContext.delete(model: FoodLog.self)
        try modelContext.delete(model: Food.self)
        try modelContext.delete(model: Symptom.self)
        try modelContext.delete(model: KnownSensitivity.self)
        try modelContext.delete(model: DietPreference.self)
        try modelContext.save()
        seedDefaultSymptomsIfNeeded()
    }

    func deleteSampleData() throws {
        let sampleFoods = fetchAllFoods().filter { $0.source == .sampleData }
        for food in sampleFoods {
            modelContext.delete(food) // cascades to its FoodLogs
        }
        let sampleSymptomLogs = fetchAllSymptomLogs().filter(\.isSampleData)
        for log in sampleSymptomLogs {
            modelContext.delete(log)
        }
        try modelContext.save()
    }

    var hasSampleData: Bool {
        fetchAllFoods().contains { $0.source == .sampleData }
    }

    // MARK: - Export

    func exportJSON() throws -> Data {
        let bundle = ExportBundle(
            exportedAt: Date(),
            foodLogs: fetchAllFoodLogs().map(FoodLogExport.init),
            symptomLogs: fetchAllSymptomLogs().map(SymptomLogExport.init),
            knownSensitivities: fetchAllKnownSensitivities().map(KnownSensitivityExport.init),
            dietPreferences: fetchSelectedDietTypes().map(\.rawValue)
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(bundle)
    }

    func exportCSV() -> String {
        var rows = ["type,date,name,severity,ingredients_or_symptoms,notes"]
        let formatter = ISO8601DateFormatter()

        for log in fetchAllFoodLogs() {
            let name = Self.csvEscape(log.food?.name ?? "Unknown food")
            let ingredients = Self.csvEscape((log.food?.normalizedIngredients ?? []).joined(separator: "; "))
            let notes = Self.csvEscape(log.notes ?? "")
            rows.append("food,\(formatter.string(from: log.dateEaten)),\(name),,\(ingredients),\(notes)")
        }

        for log in fetchAllSymptomLogs() {
            let name = Self.csvEscape(log.symptomNames)
            let notes = Self.csvEscape(log.notes ?? "")
            rows.append("symptom,\(formatter.string(from: log.dateStarted)),\(name),\(log.severity.rawValue),,\(notes)")
        }

        return rows.joined(separator: "\n")
    }

    private static func csvEscape(_ value: String) -> String {
        guard value.contains(",") || value.contains("\"") || value.contains("\n") else { return value }
        return "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
    }
}

// MARK: - Export DTOs

private struct ExportBundle: Codable {
    let exportedAt: Date
    let foodLogs: [FoodLogExport]
    let symptomLogs: [SymptomLogExport]
    let knownSensitivities: [KnownSensitivityExport]
    let dietPreferences: [String]
}

private struct KnownSensitivityExport: Codable {
    let ingredientName: String
    let kind: String
    let notes: String?
    let dateAdded: Date

    init(_ sensitivity: KnownSensitivity) {
        ingredientName = sensitivity.ingredientName
        kind = sensitivity.kind.rawValue
        notes = sensitivity.notes
        dateAdded = sensitivity.dateAdded
    }
}

private struct FoodLogExport: Codable {
    let foodName: String
    let brand: String?
    let ingredients: [String]
    let dateEaten: Date
    let servingAmount: String?
    let notes: String?

    init(_ log: FoodLog) {
        foodName = log.food?.name ?? "Unknown food"
        brand = log.food?.brand
        ingredients = log.food?.normalizedIngredients ?? []
        dateEaten = log.dateEaten
        servingAmount = log.servingAmount
        notes = log.notes
    }
}

private struct SymptomLogExport: Codable {
    let symptoms: [String]
    let severity: Int
    let dateStarted: Date
    let notes: String?

    init(_ log: SymptomLog) {
        symptoms = (log.symptoms ?? []).map(\.name)
        severity = log.severity.rawValue
        dateStarted = log.dateStarted
        notes = log.notes
    }
}
