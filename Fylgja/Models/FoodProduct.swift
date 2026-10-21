//
//  FoodProduct.swift
//  Fylgja
//
//  Created by JesterMug on 10/10/2026.
//

import Foundation

struct FoodProduct: Identifiable, Hashable {
	let barcode: String
	let name: String
	let brand: String?
	let servingSize: Double?	// grams or millilitres in one serving
	let servingLabel: String?	// as printed on the pack like "15 g"
	let unit: MeasureUnit
	let per100: Nutrients
	var isCached = false
	
	var id: String { barcode }
	
	var amountPerServing: Double {
		servingSize ?? 100
	}
	
	var servingDescription: String {
		servingLabel ?? "100 \(unit.symbol)"
	}
	
	func nutrients(servings: Double) -> Nutrients {
		nutrients(amount: amountPerServing * servings)
	}
	
	func nutrients(amount: Double) -> Nutrients {
		per100.scaled(by: amount / 100)
	}
}

extension FoodProduct {
	init(code: String, product: OpenFoodFactsProduct) {
		let name = product.productName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
		let brand = product.brands?.split(separator: ",").first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
		let label = product.servingSize?.trimmingCharacters(in: .whitespaces) ?? ""
		self.init(
			barcode: code,
			name: name.isEmpty ? "Product \(code)" : name,
			brand: brand.isEmpty ? nil : brand,
			servingSize: product.servingQuantity.flatMap { $0 > 0 ? $0 : nil },
			servingLabel: label.isEmpty ? nil : label,
			unit: MeasureUnit(servingLabel: label),
			per100: Nutrients(product.nutriments)
		)
	}
	
	init(item: FoodItem) {
		self.init(
			barcode: item.barcode,
			name: item.name,
			brand: item.brand,
			servingSize: item.servingSize,
			servingLabel: item.servingSizeLabel,
			unit: item.unit,
			per100: item.per100,
			isCached: true
		)
	}
}

extension MeasureUnit {
	init(servingLabel: String?) {
		self = (servingLabel ?? "").lowercased().contains("ml") ? .milliliters : .grams
	}
}

// MARK: Nutrients

struct Nutrients: Hashable {
	var energyKcal: Double?
	var protein: Double?
	var carbohydrates: Double?
	var sugar: Double?
	var fat: Double?
	var fibre: Double?
	var salt: Double?
	
	subscript(nutrient: Nutrient) -> Double? {
		self[keyPath: nutrient.keyPath]
	}
	
	func scaled(by factor: Double) -> Nutrients {
		var result = self
		for nutrient in Nutrient.allCases {
			result[keyPath: nutrient.keyPath] = self[nutrient].map { $0 * factor }
		}
		return result
	}
	
	var missingCount: Int {
		Nutrient.allCases.filter { self[$0] == nil }.count
	}
	
	static func total(of values: [Nutrients]) -> Nutrients {
		var total = Nutrients()
		for nutrient in Nutrient.allCases {
			let recorded = values.compactMap { $0[nutrient] }
			total[keyPath: nutrient.keyPath] = recorded.isEmpty ? nil : recorded.reduce(0, +)
		}
		return total
	}
}

extension Nutrients {
	init(_ nutriments: OpenFoodFactsNutriments?) {
		self.init(energyKcal: nutriments?.energyKcal, protein: nutriments?.proteins, carbohydrates: nutriments?.carbohydrates, sugar: nutriments?.sugars, fat: nutriments?.fat, fibre: nutriments?.fiber, salt: nutriments?.salt)
	}
}

enum Nutrient: CaseIterable {
	case energy, protein, carbohydrates, sugar, fat, fibre, salt
	
	var title: String {
		switch self {
		case .energy:
			"Energy"
		case .protein:
			"Protein"
		case .carbohydrates:
			"Carbohydrates"
		case .sugar:
			"Sugar"
		case .fat:
			"Fat"
		case .fibre:
			"Fibre"
		case .salt:
			"Salt"
		}
	}
	
	var keyPath: WritableKeyPath<Nutrients, Double?> {
		switch self {
		case .energy:
			\.energyKcal
		case .protein:
			\.protein
		case .carbohydrates:
			\.carbohydrates
		case .sugar:
			\.sugar
		case .fat:
			\.fat
		case .fibre:
			\.fibre
		case .salt:
			\.salt
		}
	}
	
	func formatted(_ value: Double) -> String {
		switch self {
		case .energy:
			"\(Int(value.rounded())) kcal"
		default:
			"\(value.formatted(.number.precision(.fractionLength(0...1)))) g"
		}
	}
}

// MARK: Cache

extension FoodItem {
	var per100: Nutrients {
		Nutrients(energyKcal: energyKcal, protein: protein, carbohydrates: carbohydrates, sugar: sugar, fat: fat, fibre: fibre, salt: salt)
	}
	
	func update(from product: FoodProduct) {
		name = product.name
		brand = product.brand
		servingSize = product.servingSize
		servingSizeLabel = product.servingLabel
		unitRaw = product.unit.rawValue
		energyKcal = product.per100.energyKcal
		protein = product.per100.protein
		carbohydrates = product.per100.carbohydrates
		sugar = product.per100.sugar
		fat = product.per100.fat
		fibre = product.per100.fibre
		salt = product.per100.salt
	}
}

extension FoodEntry {
	var nutrients: Nutrients? {
		item.map { $0.per100.scaled(by: amount / 100) }
	}
}
