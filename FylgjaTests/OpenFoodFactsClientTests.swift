//
//  OpenFoodFactsClientTests.swift
//  FylgjaTests
//
//  Created by JesterMug on 11/10/2026.
//

import Testing
import Foundation
@testable import Fylgja

@MainActor
struct OpenFoodFactsClientTests {

	final class RequestLog {
		var requests: [URLRequest] = []
	}
	
	static let fullProduct = """
	{
	  "code": "3017620422003",
	  "status": "success",
	  "product": {
		"product_name": "Hazelnut spread",
		"brands": "Sample Foods, Sample Group",
		"serving_size": "15 g",
		"serving_quantity": 15,
		"nutriments": {
		  "energy-kcal_100g": 539,
		  "proteins_100g": 6.3,
		  "carbohydrates_100g": 57.5,
		  "sugars_100g": 56.3,
		  "fat_100g": 30.9,
		  "fiber_100g": 0,
		  "salt_100g": 0.107
		}
	  }
	}
	"""
	
	static func response(status: Int, headers: [String: String] = [:]) -> URLResponse {
		let url = URL(filePath: "/")
		return HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers) ?? URLResponse(url: url, mimeType: nil, expectedContentLength: 0, textEncodingName: nil)
	}
	
	func client(json: String = "", status: Int = 200, headers: [String: String] = [:], log: RequestLog = RequestLog()) -> OpenFoodFactsClient {
		let data = Data(json.utf8)
		let reply = Self.response(status: status, headers: headers)
		return OpenFoodFactsClient { request in
			log.requests.append(request)
			return (data, reply)
		}
	}
	
	func isClose(_ value: Double?, to expected: Double) -> Bool {
		guard let value else { return false }
		return abs(value - expected) < 0.0001
	}
	
	// MARK: Decoding
	
    @Test func fullProductDecodes() async throws {
		let result = await client(json: Self.fullProduct).product(barcode: "3017620422003")
		let product = try #require(result.product)
		
		#expect(product.barcode == "3017620422003")
		#expect(product.name == "Hazelnut spread")
		#expect(product.brand == "Sample Foods")
		#expect(product.servingSize == 15)
		#expect(product.servingDescription == "15 g")
		#expect(product.unit == .grams)
		#expect(product.per100.energyKcal == 539)
		#expect(product.per100.fibre == 0)
		#expect(product.per100.missingCount == 0)
		#expect(!product.isCached)
		#expect(isClose(product.nutrients(servings: 2).energyKcal, to: 161.7))
    }
	
	@Test func productWithoutNutrimentsStillDecodes() async throws {
		let json = #"{"code": "5000000000001", "product": {"product_name": "Plain crackers"}}"#
		let product = try #require(await client(json: json).product(barcode: "5000000000001").product)
		
		#expect(product.name == "Plain crackers")
		#expect(product.brand == nil)
		#expect(product.per100.missingCount == Nutrient.allCases.count)
		#expect(product.amountPerServing == 100)
		#expect(product.servingDescription == "100 g")
	}
	
	@Test func numbersSentAsStringsAreRead() async throws {
		let json = """
		{"code": "5000000000002", "product": {"product_name": "Oat drink", "serving_size": "250 ml",
		 "serving_quantity": "250", "nutriments": {"energy-kcal_100g": "46", "fat_100g": "1,5", "proteins_100g": " 0.3 "}}}
		"""
		let product = try #require(await client(json: json).product(barcode: "5000000000002").product)
		
		#expect(product.servingSize == 250)
		#expect(product.unit == .milliliters)
		#expect(product.per100.energyKcal == 46)
		#expect(product.per100.fat == 1.5)
		#expect(product.per100.protein == 0.3)
	}
	
	@Test func malformedFieldIsTreatedAsMissing() async throws {
		let json = #"{"code": "5000000000003", "product": {"product_name": 42, "brands": ["Sample Foods"]}}"#
		let product = try #require(await client(json: json).product(barcode: "5000000000003").product)
		
		#expect(product.name == "Product 5000000000003")
		#expect(product.brand == nil)
	}
	
	// MARK: Responses
	
	@Test func successWithoutAProductIsNotFound() async {
		let result = await client(json: #"{"code": "5000000000004", "status": "failure"}"#).product(barcode: "5000000000004")
		#expect(result == .notFound)
	}
	
	@Test func status404IsNotFound() async {
		#expect(await client(status: 404).product(barcode: "5000000000005") == .notFound)
	}
	
	@Test func status429ReadsRetryAfter() async {
		let busy = client(status: 429, headers: ["Retry-After": "42"])
		#expect(await busy.product(barcode: "5000000000006") == .rateLimited(retryAfter: 42))
		#expect(await client(status: 429).product(barcode: "5000000000006") == .rateLimited(retryAfter: nil))
	}
	
	@Test func serverErrorFails() async {
		#expect(await client(status: 500).product(barcode: "5000000000007") == .failed)
	}
	
	@Test func noConnectionIsOffline() async {
		let offline = OpenFoodFactsClient { _ in throw URLError(.notConnectedToInternet) }
		#expect(await offline.product(barcode: "5000000000008") == .offline)
	}
	
	@Test func timeoutFails() async {
		let slow = OpenFoodFactsClient { _ in throw URLError(.timedOut) }
		#expect(await slow.product(barcode: "5000000000009") == .failed)
	}
	
	// MARK: Requests
	
	@Test func invalidBarcodeSendsNoRequest() async {
		let log = RequestLog()
		let lookup = client(log: log)
		#expect(await lookup.product(barcode: "12ab") == .invalidBarcode)
		#expect(await lookup.product(barcode: "1234567") == .invalidBarcode)
		#expect(log.requests.isEmpty)
	}
	
	@Test func requestAsksForOneProductAndIdentifiesTheApp() async throws {
		let log = RequestLog()
		_ = await client(json: Self.fullProduct, log: log).product(barcode: "3017 6204 22003")
		
		let request = try #require(log.requests.first)
		let url = try #require(request.url)
		let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
		#expect(log.requests.count == 1)
		#expect(url.host() == "world.openfoodfacts.org")
		#expect(url.path() == "/api/v3/product/3017620422003")
		#expect(components.queryItems?.first { $0.name == "fields" }?.value == OpenFoodFactsClient.fields)
		#expect(request.value(forHTTPHeaderField: "User-Agent")?.hasPrefix("Fylgja/") == true)
	}
	
	@Test func twelveDigitCodeAlsoMatchesItsThirteenDigitForm() {
		#expect(FoodBarcode.candidates(for: "123456789012") == ["123456789012", "0123456789012"])
		#expect(FoodBarcode.candidates(for: "3017620422003") == ["3017620422003"])
	}
}

extension FoodLookup {
	var product: FoodProduct? {
		if case .found(let product) = self { product } else { nil }
	}
}
