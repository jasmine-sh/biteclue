//
//  BarcodeScanViewModel.swift
//  biteclue
//

import Foundation

@MainActor
@Observable
final class BarcodeScanViewModel {
    enum State: Equatable {
        case scanning
        case lookingUp(barcode: String)
        case found(FoodSearchResult)
        case notFound(barcode: String)
        case error(String)
    }

    private(set) var state: State = .scanning
    let scannerService = BarcodeScannerService()
    private let foodService: FoodServicing

    init(foodService: FoodServicing = FoodService()) {
        self.foodService = foodService
    }

    func handleScannedCode(_ code: String) {
        guard case .scanning = state else { return }
        state = .lookingUp(barcode: code)
        Task {
            do {
                if let result = try await foodService.getFoodByBarcode(code) {
                    state = .found(result)
                } else {
                    state = .notFound(barcode: code)
                }
            } catch {
                state = .error((error as? LocalizedError)?.errorDescription ?? "Something went wrong. Please try again.")
            }
        }
    }

    func reset() {
        state = .scanning
        scannerService.resetForNextScan()
    }
}
