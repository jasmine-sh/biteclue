//
//  SeedDataService.swift
//  biteclue
//
//  Generates an optional, clearly-labeled demo dataset so the Insights
//  screen has something to show immediately. Every food it creates has
//  `source == .sampleData` and every symptom log is flagged
//  `isSampleData`, so `PersistenceService.deleteSampleData()` can remove all
//  of it without touching anything the user actually logged.
//
//  The data is deliberately constructed (not random) so dairy consistently
//  precedes bloating while wheat-only meals mostly don't — enough signal
//  for the analysis engine to surface a meaningful demo association, while
//  still showing the confounding-ingredient caveat (wheat rides along with
//  milk in pizza and the cheese sandwich, so it shows some elevation too).
//

import Foundation
import SwiftData

@MainActor
enum SeedDataService {
    static func generateSampleDataIfNeeded(context: ModelContext) {
        let persistence = PersistenceService(modelContext: context)
        guard !persistence.hasSampleData else { return }
        generate(context: context, persistence: persistence)
    }

    private static func generate(context: ModelContext, persistence: PersistenceService) {
        persistence.seedDefaultSymptomsIfNeeded()
        let calendar = Calendar.current
        let today = Date()

        func makeFood(_ name: String, brand: String?, ingredients: [String], serving: String) -> Food {
            let food = Food(
                name: name,
                brand: brand,
                ingredientsRawText: ingredients.joined(separator: ", "),
                normalizedIngredients: ingredients,
                servingSize: serving,
                source: .sampleData
            )
            context.insert(food)
            return food
        }

        let yogurt = makeFood("Greek Yogurt", brand: "Farmstead Creamery", ingredients: ["milk", "live cultures", "cream"], serving: "1 cup")
        let pizza = makeFood("Cheese Pizza", brand: "Tony's Kitchen", ingredients: ["wheat", "milk", "tomato", "yeast", "salt"], serving: "2 slices")
        let iceCream = makeFood("Chocolate Ice Cream", brand: "Cold Stone Farms", ingredients: ["milk", "sugar", "cocoa", "cream"], serving: "1 cup")
        let sandwich = makeFood("Cheddar Cheese Sandwich", brand: nil, ingredients: ["wheat", "milk", "butter"], serving: "1 sandwich")
        let pasta = makeFood("Pasta with Marinara", brand: nil, ingredients: ["wheat", "semolina", "tomato", "garlic", "olive oil"], serving: "1 bowl")
        let granola = makeFood("Granola", brand: "Nature's Path", ingredients: ["oats", "honey", "almonds", "sugar"], serving: "1/2 cup")
        let oatmeal = makeFood("Oatmeal", brand: nil, ingredients: ["oats", "water", "cinnamon"], serving: "1 bowl")
        let salad = makeFood("Grilled Chicken Salad", brand: nil, ingredients: ["chicken", "lettuce", "olive oil"], serving: "1 bowl")
        let eggs = makeFood("Scrambled Eggs", brand: nil, ingredients: ["eggs", "butter"], serving: "2 eggs")
        let apple = makeFood("Apple", brand: nil, ingredients: ["apple"], serving: "1 medium")

        let existingSymptoms = persistence.fetchAllSymptoms()
        func symptom(named name: String) -> Symptom {
            if let match = existingSymptoms.first(where: { $0.name == name }) { return match }
            let created = Symptom(name: name, iconName: "questionmark.circle")
            context.insert(created)
            return created
        }
        let bloating = symptom(named: DefaultSymptom.bloating.rawValue)
        let nausea = symptom(named: DefaultSymptom.nausea.rawValue)
        let headache = symptom(named: DefaultSymptom.headache.rawValue)

        func date(daysAgo: Int, hour: Int) -> Date {
            let day = calendar.date(byAdding: .day, value: -daysAgo, to: today) ?? today
            return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
        }

        @discardableResult
        func logFood(_ food: Food, daysAgo: Int, hour: Int) -> FoodLog {
            let log = FoodLog(food: food, dateEaten: date(daysAgo: daysAgo, hour: hour))
            context.insert(log)
            return log
        }

        func logSymptom(_ symptoms: [Symptom], after foodDate: Date, delayHours: Double, severity: SymptomSeverity) {
            let symptomDate = foodDate.addingTimeInterval(delayHours * 3600)
            let log = SymptomLog(symptoms: symptoms, severity: severity, dateStarted: symptomDate, isSampleData: true)
            context.insert(log)
        }

        var dairyExposureCount = 0
        var wheatOnlyExposureCount = 0

        for day in stride(from: 20, through: 0, by: -1) {
            switch day % 3 {
            case 0:
                let log = logFood(yogurt, daysAgo: day, hour: 8)
                dairyExposureCount += 1
                if dairyExposureCount % 4 != 0 {
                    logSymptom([bloating], after: log.dateEaten, delayHours: 3, severity: day % 6 == 0 ? .severe : .moderate)
                }
            case 1:
                logFood(oatmeal, daysAgo: day, hour: 8)
            default:
                logFood(granola, daysAgo: day, hour: 8)
            }

            switch day % 4 {
            case 0:
                let log = logFood(pizza, daysAgo: day, hour: 13)
                dairyExposureCount += 1
                if dairyExposureCount % 4 != 0 {
                    logSymptom([bloating], after: log.dateEaten, delayHours: 4, severity: .moderate)
                }
            case 1:
                let log = logFood(pasta, daysAgo: day, hour: 13)
                wheatOnlyExposureCount += 1
                if wheatOnlyExposureCount % 6 == 0 {
                    logSymptom([headache], after: log.dateEaten, delayHours: 5, severity: .mild)
                }
            case 2:
                logFood(salad, daysAgo: day, hour: 13)
            default:
                logFood(apple, daysAgo: day, hour: 13)
            }

            switch day % 3 {
            case 0:
                let log = logFood(iceCream, daysAgo: day, hour: 20)
                dairyExposureCount += 1
                if dairyExposureCount % 4 != 0 {
                    logSymptom([bloating, nausea], after: log.dateEaten, delayHours: 2.5, severity: .moderate)
                }
            case 1:
                logFood(eggs, daysAgo: day, hour: 19)
            default:
                let log = logFood(sandwich, daysAgo: day, hour: 19)
                dairyExposureCount += 1
                if dairyExposureCount % 4 != 0 {
                    logSymptom([bloating], after: log.dateEaten, delayHours: 3.5, severity: .moderate)
                }
            }
        }

        try? context.save()
    }
}
