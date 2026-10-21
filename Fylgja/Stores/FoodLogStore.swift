//
//  FoodLogStore.swift
//  Fylgja
//
//  Created by JesterMug on 10/10/2026.
//

import Foundation
import SwiftData
import Observation

@Observable
final class FoodLogStore {
	private let context: ModelContext
	private let progression: ProgressionStore
	private let client: OpenFoodFactsClient
	
	init(context: ModelContext, progression: ProgressionStore, client: OpenFoodFactsClient = OpenFoodFactsClient()) {
		self.context = context
		self.progression = progression
		self.client = client
	}
	
	/// A food that has been logged before loads from the phone.
	func lookup(_ typed: String) async -> FoodLookup {
		guard let code = FoodBarcode.cleaned(typed) else {
			return .invalidBarcode
		}
		
		if let item = cachedItem(for: code) {
			return .found(FoodProduct(item: item))
		}
		return await client.product(barcode: code)
	}
	
	/// Foods already on the phone whose name or brand matches so search shows them first
	func cachedFoods(matching text: String) -> [FoodProduct] {
		let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
		guard !query.isEmpty else { return [] }
		
		let items = (try? context.fetch(FetchDescriptor<FoodItem>(sortBy: [SortDescriptor(\.name)]))) ?? []
		return items
			.filter { $0.name.localizedStandardContains(query) || ($0.brand?.localizedStandardContains(query) ?? false) }
			.map { FoodProduct(item: $0) }
	}
	
	func search(_ text: String) async -> FoodSearch {
		await client.search(text)
	}
	
	/// Logs a number of servings
	func log(_ product: FoodProduct, servings: Double, at date: Date = .now, calendar: Calendar = .current) throws {
		try log(product, amount: product.amountPerServing * servings, servings: servings, at: date, calendar: calendar)
	}
	
	/// Adds the entry, awards the day's food XP once, and re-evaluates Level, stats and rank in one save
	func log(_ product: FoodProduct, amount: Double, servings: Double? = nil, at date: Date = .now, calendar: Calendar = .current) throws {
		do {
			let item = cachedItem(for: product.barcode) ?? insertItem(for: product)
			if !product.isCached {
				item.update(from: product)
				item.fetchedAt = date
			}
			
			context.insert(FoodEntry(item: item, amount: amount, date: date, servings: servings))
			
			let source = XPSource.foodDay.rawValue
			let foodDays = FetchDescriptor<XPEvent>(predicate: #Predicate { $0.sourceRaw == source })
			let existing = Set(try context.fetch(foodDays).map(\.sourceID))
			if let award = XPAwarder.foodDayEvent(on: date, existing: existing, calendar: calendar) {
				context.insert(award)
			}
			
			try progression.reevaluate()
			try context.save()
		} catch {
			context.rollback()
			progression.refresh()
			throw error
		}
	}
	
	static func entryDate(for day: Date, now: Date = .now, calendar: Calendar = .current) -> Date {
		if calendar.isDate(now, inSameDayAs: day) {
			return now
		}
		
		return calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day) ?? day
	}
	
	func delete(_ entry: FoodEntry) throws {
		context.delete(entry)
		
		do {
			try context.save()
		} catch {
			context.rollback()
			throw error
		}
	}
	
	private func cachedItem(for code: String) -> FoodItem? {
		for candidate in FoodBarcode.candidates(for: code) {
			var descriptor = FetchDescriptor<FoodItem>(predicate: #Predicate { $0.barcode == candidate })
			descriptor.fetchLimit = 1
			// A failed cache read instead asks Open Food Facts
			if let item = try? context.fetch(descriptor).first {
				return item
			}
		}
		return nil
	}
	
	private func insertItem(for product: FoodProduct) -> FoodItem {
		let item = FoodItem(barcode: product.barcode, name: product.name, brand: product.brand, unit: product.unit)
		context.insert(item)
		return item
	}
}
