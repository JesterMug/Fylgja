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
	static let offlineErrors: Set<URLError.Code> = [.notConnectedToInternet, .networkConnectionLost, .dataNotAllowed]
	
	private let load: Loader
	
	init(load: @escaping Loader = { try await URLSession.shared.data(for: $0) }) {
		self.load = load
	}
	
	func product(barcode typed: String) async -> FoodLookup {
		guard let code = FoodBarcode.cleaned(typed), let request = Self.request(for: code) else {
			return .invalidBarcode
		}
		
		do {
			let (data, response) = try await load(request)
			let http = response as? HTTPURLResponse
			switch http?.statusCode ?? 0 {
			case 200..<300:
				let decoded = try JSONDecoder().decode(OpenFoodFactsProductResponse.self, from: data)
				guard let product = decoded.product else {
					return .notFound
				}
				return .found(FoodProduct(code: decoded.code ?? code, product: product))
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
	
	static func request(for code: String) -> URLRequest? {
		var components = URLComponents()
		components.scheme = "https"
		components.host = "world.openfoodfacts.org"
		components.path = "/api/v3/product/\(code)"
		components.queryItems = [URLQueryItem(name: "fields", value: fields)]
		guard let url = components.url else { return nil }
		
		var request = URLRequest(url: url)
		request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
		request.timeoutInterval = 15
		return request
	}
}
