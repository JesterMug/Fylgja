//
//  ProductSearchResult.swift
//  Fylgja
//
//  Created by JesterMug on 12/10/2026.
//

import Foundation

/// One row of product search. Choosing it looks the product up in full for Confirm.
struct ProductSearchResult: Identifiable, Hashable {
	/// The four values a row's completeness pips stand for
	static let mainNutrients: [Nutrient] = [.energy, .protein, .carbohydrates, .fat]
	
	let barcode: String
	let name: String
	let brand: String?
	let unit: MeasureUnit
	let per100: Nutrients
	var isCached = false
	
	var id: String { barcode }
	
	var recordedMainValues: Int {
		Self.mainNutrients.filter { per100[$0] != nil }.count
	}
}

extension ProductSearchResult {
	init(product: FoodProduct) {
		self.init(barcode: product.barcode, name: product.name, brand: product.brand, unit: product.unit, per100: product.per100, isCached: product.isCached)
	}
	
	init?(hit: OpenFoodFactsSearchHit) {
		guard let code = hit.code.flatMap({ FoodBarcode.cleaned($0) }) else { return nil }
		let name = hit.productName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
		self.init(
			barcode: code,
			name: name.isEmpty ? "Product \(code)" : name,
			brand: hit.brands.first.flatMap { Self.brandName(fromTag: $0) },
			unit: MeasureUnit(servingLabel: hit.servingSize),
			per100: Nutrients(hit.nutriments)
		)
	}
	
	static func brandName(fromTag tag: String) -> String? {
		let words = tag.split(separator: ":").last.map(String.init) ?? tag
		let name = words.replacingOccurrences(of: "-", with: " ").trimmingCharacters(in: .whitespaces)
		return name.isEmpty ? nil : name.capitalized
	}
}
