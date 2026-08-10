//
//  BarcodeLookupTests.swift
//  biteclueTests
//

import Testing
import Foundation
@testable import biteclue

private final class MockNetworkService: NetworkServicing {
    enum MockResult {
        case success(Any)
        case failure(Error)
    }

    var result: MockResult?

    func fetchJSON<T>(_ type: T.Type, from url: URL) async throws -> T where T: Decodable {
        guard let result else { throw NetworkError.unknown }
        switch result {
        case .success(let value):
            guard let typed = value as? T else { throw NetworkError.decodingFailed }
            return typed
        case .failure(let error):
            throw error
        }
    }
}

@Suite("Barcode lookup")
struct BarcodeLookupTests {

    @Test("A valid barcode returns a normalized product")
    func validProduct() async throws {
        let mock = MockNetworkService()
        mock.result = .success(OFFProductResponse(
            status: 1,
            product: OFFProduct(
                code: "0123456789",
                productName: "Greek Yogurt",
                brands: "Chobani, Extra",
                ingredientsText: "Milk, Live Cultures",
                servingSize: "1 cup",
                quantity: "500g"
            )
        ))
        let service = FoodService(network: mock)

        let result = try await service.getFoodByBarcode("0123456789")
        let unwrapped = try #require(result)
        #expect(unwrapped.name == "Greek Yogurt")
        #expect(unwrapped.brand == "Chobani")
        #expect(unwrapped.normalizedIngredients == ["milk", "live cultures"])
    }

    @Test("A barcode with no matching product returns nil, not an error")
    func productNotFound() async throws {
        let mock = MockNetworkService()
        mock.result = .success(OFFProductResponse(status: 0, product: nil))
        let service = FoodService(network: mock)

        let result = try await service.getFoodByBarcode("0000000000")
        #expect(result == nil)
    }

    @Test("A network failure propagates as a NetworkError")
    func networkErrorPropagates() async {
        let mock = MockNetworkService()
        mock.result = .failure(NetworkError.offline)
        let service = FoodService(network: mock)

        await #expect(throws: NetworkError.self) {
            _ = try await service.getFoodByBarcode("0123456789")
        }
    }
}
