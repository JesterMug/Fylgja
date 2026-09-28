//
//  FoodItem.swift
//  Fylgja
//
//  Created by JesterMug on 27/9/2026.
//

import Foundation
import SwiftData

enum MeasureUnit: String, Codable, CaseIterable {
	case grams
	case milliliters
	
	var symbol: String {
		switch self {
		case .grams: return "g"
		case .milliliters: return "ml"
		}
	}
}

@Model
final class FoodItem {
	@Attribute(.unique) var barcode: String
	var name: String
	var brand: String?
	var fetchedAt: Date
	var servingSize: Double?
	var servingSizeLabel: String?
	var unitRaw: String
	
	@Relationship(deleteRule: .nullify, inverse: \FoodEntry.item)
	var entries: [FoodEntry] = []
	
	var energyKcal: Double?
	var protein: Double?
	var carbohydrates: Double?
	var fat: Double?
	var sugar: Double?
	var fibre: Double?
	var salt: Double?
	
	var unit: MeasureUnit {
		get { MeasureUnit(rawValue: unitRaw) ?? .grams }
	}
	
	init(barcode: String, name: String, brand: String? = nil, fetchedAt: Date = .init(), unit: MeasureUnit = .grams) {
		self.barcode = barcode
		self.name = name
		self.brand = brand
		self.fetchedAt = fetchedAt
		self.unitRaw = unit.rawValue
	}
}
