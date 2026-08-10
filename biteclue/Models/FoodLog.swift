//
//  FoodLog.swift
//  biteclue
//
//  A single instance of a user eating a `Food`.
//

import Foundation
import SwiftData

@Model
final class FoodLog {
    var id: UUID = UUID()
    var food: Food?
    var dateEaten: Date = Date()
    var servingAmount: String?
    var notes: String?

    init(
        id: UUID = UUID(),
        food: Food?,
        dateEaten: Date = Date(),
        servingAmount: String? = nil,
        notes: String? = nil
    ) {
        self.id = id
        self.food = food
        self.dateEaten = dateEaten
        self.servingAmount = servingAmount
        self.notes = notes
    }
}
