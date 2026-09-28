//
//  FoodEntry.swift
//  Fylgja
//
//  Created by JesterMug on 27/9/2026.
//

import Foundation
import SwiftData

@Model
final class FoodEntry {
	@Attribute(.unique) var id: UUID
	var item: FoodItem?
	var amount: Double
	var date: Date
	var servings: Double?
	
	var unit: MeasureUnit {
		get { item?.unit ?? .grams }
	}
	
	init(item: FoodItem? = nil, amount: Double, date: Date = Date(), servings: Double? = nil) {
		self.id = UUID()
		self.item = item
		self.amount = amount
		self.date = date
		self.servings = servings
	}
}
