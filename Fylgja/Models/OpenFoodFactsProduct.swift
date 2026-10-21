//
//  OpenFoodFactsProduct.swift
//  Fylgja
//
//  Created by JesterMug on 10/10/2026.
//

import Foundation

nonisolated struct OpenFoodFactsProductResponse: Decodable {
	let code: String?
	let product: OpenFoodFactsProduct?
}

nonisolated struct OpenFoodFactsProduct: Decodable {
	let productName: String?
	let brands: String?
	let servingSize: String?
	let servingQuantity: Double?
	let nutriments: OpenFoodFactsNutriments?
	
	enum CodingKeys: String, CodingKey {
		case productName = "product_name"
		case brands
		case servingSize = "serving_size"
		case servingQuantity = "serving_quantity"
		case nutriments
	}
	
	init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		productName = try? container.decodeIfPresent(String.self, forKey: .productName)
		brands = try? container.decodeIfPresent(String.self, forKey: .brands)
		servingSize = try? container.decodeIfPresent(String.self, forKey: .servingSize)
		servingQuantity = LenientNumber.decode(container, .servingQuantity)
		nutriments = try? container.decodeIfPresent(OpenFoodFactsNutriments.self, forKey: .nutriments)
	}
}

/// Values per 100 g or per 100 ml for drinks
nonisolated struct OpenFoodFactsNutriments: Decodable {
	let energyKcal: Double?
	let proteins: Double?
	let carbohydrates: Double?
	let sugars: Double?
	let fat: Double?
	let fiber: Double?
	let salt: Double?
	
	enum CodingKeys: String, CodingKey {
		case energyKcal = "energy-kcal_100g"
		case proteins = "proteins_100g"
		case carbohydrates = "carbohydrates_100g"
		case sugars = "sugars_100g"
		case fat = "fat_100g"
		case fiber = "fiber_100g"
		case salt = "salt_100g"
	}
	
	init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		energyKcal = LenientNumber.decode(container, .energyKcal)
		proteins = LenientNumber.decode(container, .proteins)
		carbohydrates = LenientNumber.decode(container, .carbohydrates)
		sugars = LenientNumber.decode(container, .sugars)
		fat = LenientNumber.decode(container, .fat)
		fiber = LenientNumber.decode(container, .fiber)
		salt = LenientNumber.decode(container, .salt)
	}
}

/// Open Food Facts sometimes sends numbers as strings
nonisolated enum LenientNumber {
	static func decode<Key: CodingKey>(_ container: KeyedDecodingContainer<Key>, _ key: Key) -> Double? {
		if let number = try? container.decodeIfPresent(Double.self, forKey: key) {
			return number
		}
		
		guard let text = try? container.decodeIfPresent(String.self, forKey: key) else {
			return nil
		}
		
		return Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
	}
}

// MARK: Search

/// A product search response from Search-a-licious
nonisolated struct OpenFoodFactsSearchResponse: Decodable {
	let hits: [OpenFoodFactsSearchHit]
}

nonisolated struct OpenFoodFactsSearchHit: Decodable {
	let code: String?
	let productName: String?
	let brands: [String]
	let servingSize: String?
	let nutriments: OpenFoodFactsNutriments?
	
	enum CodingKeys: String, CodingKey {
		case code
		case productName = "product_name"
		case brands
		case servingSize = "serving_size"
		case nutriments
	}
	
	init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		code = try? container.decodeIfPresent(String.self, forKey: .code)
		productName = try? container.decodeIfPresent(String.self, forKey: .productName)
		if let tags = try? container.decodeIfPresent([String].self, forKey: .brands) {
			brands = tags
		} else if let text = try? container.decodeIfPresent(String.self, forKey: .brands) {
			brands = text.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
		} else {
			brands = []
		}
		servingSize = try? container.decodeIfPresent(String.self, forKey: .servingSize)
		nutriments = try? container.decodeIfPresent(OpenFoodFactsNutriments.self, forKey: .nutriments)
	}
}
