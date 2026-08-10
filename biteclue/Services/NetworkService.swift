//
//  NetworkService.swift
//  biteclue
//
//  Thin generic HTTP/JSON client shared by services that talk to the
//  network. Centralizing this keeps error handling (offline, rate limits,
//  malformed responses) consistent and out of the view layer.
//

import Foundation

enum NetworkError: Error, LocalizedError, Equatable {
    case offline
    case invalidURL
    case notFound
    case rateLimited
    case server(statusCode: Int)
    case decodingFailed
    case unknown

    var errorDescription: String? {
        switch self {
        case .offline:
            return "You're offline. Connect to the internet to search or scan foods."
        case .invalidURL:
            return "Something went wrong building that request."
        case .notFound:
            return "We couldn't find that."
        case .rateLimited:
            return "Too many requests right now. Please try again in a moment."
        case .server(let statusCode):
            return "The food database returned an error (\(statusCode))."
        case .decodingFailed:
            return "We received an unexpected response from the food database."
        case .unknown:
            return "Something went wrong. Please try again."
        }
    }
}

protocol NetworkServicing {
    func fetchJSON<T: Decodable>(_ type: T.Type, from url: URL) async throws -> T
}

final class NetworkService: NetworkServicing {
    private let session: URLSession
    private let decoder: JSONDecoder
    /// Identifies the app to third-party APIs per their usage guidelines.
    /// No credentials are ever sent — this is informational only.
    private let userAgent = "BiteClue-iOS/1.0 (https://example.com; contact@example.com)"

    init(session: URLSession = .shared) {
        self.session = session
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        self.decoder = decoder
    }

    func fetchJSON<T: Decodable>(_ type: T.Type, from url: URL) async throws -> T {
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 15

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let urlError as URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .timedOut:
                throw NetworkError.offline
            default:
                throw NetworkError.unknown
            }
        } catch {
            throw NetworkError.unknown
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.unknown
        }

        switch httpResponse.statusCode {
        case 200...299:
            break
        case 404:
            throw NetworkError.notFound
        case 429:
            throw NetworkError.rateLimited
        case 400...499, 500...599:
            throw NetworkError.server(statusCode: httpResponse.statusCode)
        default:
            throw NetworkError.unknown
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw NetworkError.decodingFailed
        }
    }
}
