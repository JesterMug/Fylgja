//
//  OpenFoodFactsClient.swift
//  Fylgja
//
//  Created by JesterMug on 10/10/2026.
//

import Foundation

enum FoodLookup: Equatable {
	case found(FoodProduct)
	case notFound
	case invalidBarcode
	case offline
	case rateLimited(retryAfter: Int?)
	case failed
}

enum FoodSearch: Equatable {
	case results([ProductSearchResult])
	case offline
	case rateLimited(retryAfter: Int?)
	case failed
}

enum FoodBarcode {
	static let lengths = 8...14
	
	static func cleaned(_ typed: String) -> String? {
		let digits = typed.filter { $0.isASCII && $0.isNumber }
		return lengths.contains(digits.count) ? digits : nil
	}
	
	/// A 12-digit UPC-A code is the same product as its 13-digit EAN form with a leading zero
	static func candidates(for code: String) -> [String] {
		code.count == 12 ? [code, "0" + code] : [code]
	}
}

struct OpenFoodFactsClient {
	typealias Loader = (URLRequest) async throws -> (Data, URLResponse)
	
	static let userAgent = "Fylgja/1.0 (https://github.com/JesterMug/Fylgja)"
	static let fields = "code,product_name,brands,serving_size,serving_quantity,nutriments"
	static let searchFields = "code,product_name,brands,serving_size,nutriments"
	static let searchPageSize = 20
	/// The wait used when a 429 arrives without a Retry-After header
	static let defaultRetrySeconds = 60
	static let offlineErrors: Set<URLError.Code> = [.notConnectedToInternet, .networkConnectionLost, .dataNotAllowed]
	
	private let load: Loader
	
	init(load: @escaping Loader = { try await URLSession.shared.data(for: $0) }) {
		self.load = load
	}
	
	func product(barcode typed: String) async -> FoodLookup {
		guard let code = FoodBarcode.cleaned(typed), let request = Self.request(for: code) else {
			return .invalidBarcode
		}
		
		switch await send(request) {
		case .success(let data):
			guard let decoded = try? JSONDecoder().decode(OpenFoodFactsProductResponse.self, from: data) else {
				return .failed
			}
			guard let product = decoded.product else {
				return .notFound
			}
			return .found(FoodProduct(code: decoded.code ?? code, product: product))
		case .notFound:
			return .notFound
		case .rateLimited(let seconds):
			return .rateLimited(retryAfter: seconds)
		case .offline:
			return .offline
		case .failed:
			return .failed
		}
	}
	
	/// One request per search pressed only as Open Food Facts allows ten searches a minute
	func search(_ text: String) async -> FoodSearch {
		let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
		guard !query.isEmpty, let request = Self.searchRequest(for: query) else {
			return .results([])
		}
		
		switch await send(request) {
		case .success(let data):
			guard let decoded = try? JSONDecoder().decode(OpenFoodFactsSearchResponse.self, from: data) else {
				return .failed
			}
			return .results(decoded.hits.compactMap { ProductSearchResult(hit: $0) })
		case .rateLimited(let seconds):
			return .rateLimited(retryAfter: seconds)
		case .offline:
			return .offline
		case .notFound, .failed:
			return .failed
		}
	}
	
	/// When Open Food Facts accepts requests again after a 429
	static func retryDate(after seconds: Int?, from now: Date = .now) -> Date {
		now.addingTimeInterval(TimeInterval(seconds ?? defaultRetrySeconds))
	}
	
	static func request(for code: String) -> URLRequest? {
		makeRequest(host: "world.openfoodfacts.org", path: "/api/v3/product/\(code)", query: [URLQueryItem(name: "fields", value: fields)])
	}
	
	static func searchRequest(for query: String) -> URLRequest? {
		makeRequest(host: "search.openfoodfacts.org", path: "/search", query: [
			URLQueryItem(name: "q", value: query),
			URLQueryItem(name: "page_size", value: String(searchPageSize)),
			URLQueryItem(name: "fields", value: searchFields)
		])
	}
	
	// MARK: Sending
	
	/// What came back before it's read as a product or as search results
	private enum Reply {
		case success(Data)
		case notFound
		case rateLimited(retryAfter: Int?)
		case offline
		case failed
	}
	
	private func send(_ request: URLRequest) async -> Reply {
		do {
			let (data, response) = try await load(request)
			let http = response as? HTTPURLResponse
			switch http?.statusCode ?? 0 {
			case 200..<300:
				return .success(data)
			case 404:
				return .notFound
			case 429:
				return .rateLimited(retryAfter: http?.value(forHTTPHeaderField: "Retry-After").flatMap { Int($0) })
			default:
				return .failed
			}
		} catch let error as URLError where Self.offlineErrors.contains(error.code) {
			return .offline
		} catch {
			return .failed
		}
	}
	
	private static func makeRequest(host: String, path: String, query: [URLQueryItem]) -> URLRequest? {
		var components = URLComponents()
		components.scheme = "https"
		components.host = host
		components.path = path
		components.queryItems = query
		guard let url = components.url else { return nil }
		
		var request = URLRequest(url: url)
		request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
		request.timeoutInterval = 15
		return request
	}
}
