//
//  FoodLogStoreTests.swift
//  FylgjaTests
//
//  Created by JesterMug on 11/10/2026.
//

import Testing
import Foundation
import SwiftData
@testable import Fylgja

@MainActor
struct FoodLogStoreTests {

	struct NoHealth: HealthDataProviding {
		func requestAuthorization() async throws {}
		func newSamples(since anchors: [String: Data]) async throws -> HealthUpdate {
			HealthUpdate(samples: [], anchors: anchors)
		}
		func days(from start: Date, to end: Date) async throws -> [HealthDay] { [] }
	}
	
	final class LoadCounter {
		var calls = 0
	}
	
	let container: ModelContainer
	let progression: ProgressionStore
	let food: FoodLogStore
	let loads: LoadCounter
	
	/// Every network lookup answers 404, and the counter shows whether one was made
	init() throws {
		let container = try ModelContainer(for: Schema(AppModel.models), configurations: ModelConfiguration(isStoredInMemoryOnly: true))
		try PlayerSetup.createIfNeeded(in: container.mainContext)
		let progression = ProgressionStore(context: container.mainContext, health: NoHealth())
		
		let loads = LoadCounter()
		let reply = OpenFoodFactsClientTests.response(status: 404)
		let client = OpenFoodFactsClient { _ in
			loads.calls += 1
			return (Data(), reply)
		}
		
		self.container = container
		self.progression = progression
		self.loads = loads
		food = FoodLogStore(context: container.mainContext, progression: progression, client: client)
	}
	
	var context: ModelContext {
		container.mainContext
	}
	
	func product(barcode: String = "3017620422003") -> FoodProduct {
		FoodProduct(barcode: barcode, name: "Hazelnut spread", brand: "Sample Foods", servingSize: 15, servingLabel: "15 g", unit: .grams, per100: Nutrients(energyKcal: 539, protein: 6.3))
	}
	
    @Test func loggingTwiceInADayAwardsFoodXPOnce() throws {
		try food.log(product(), servings: 1)
		try food.log(product(), servings: 2)
		
		let entries = try context.fetch(FetchDescriptor<FoodEntry>(sortBy: [SortDescriptor(\.amount)]))
		#expect(entries.map(\.amount) == [15, 30])
		#expect(try context.fetchCount(FetchDescriptor<FoodItem>()) == 1)
		
		let events = try context.fetch(FetchDescriptor<XPEvent>())
		#expect(events.count == 1)
		let award = try #require(events.first)
		#expect(award.source == .foodDay)
		#expect(award.value == XPAwarder.foodDayXP)
		#expect(award.statKey == .will)
		#expect(progression.totalXP == XPAwarder.foodDayXP)
    }
	
	@Test func foodAndAWorkoutMakeAPillarDay() throws {
		let end = Date.now
		let workout = HealthSample(id: UUID(), kind: .workout, start: end.addingTimeInterval(-30 * 60), end: end, value: 0, workoutType: nil)
		context.insert(SessionSignal(sample: workout))
		
		try food.log(product(), servings: 1)
		
		let ids = try context.fetch(FetchDescriptor<XPEvent>()).map(\.sourceID)
		#expect(ids.contains { $0.hasPrefix("food-") })
		#expect(ids.contains { $0.hasPrefix("pillars-") })
		#expect(progression.totalXP == XPAwarder.foodDayXP + XPAwarder.pillarDayXP)
		#expect((progression.stats[.will] ?? 0) > 0)
	}
	
	@Test func deletingAnEntryKeepsTheDaysXP() throws {
		try food.log(product(), servings: 1)
		let entry = try #require(try context.fetch(FetchDescriptor<FoodEntry>()).first)
		
		try food.delete(entry)
		
		#expect(try context.fetchCount(FetchDescriptor<FoodEntry>()) == 0)
		#expect(try context.fetchCount(FetchDescriptor<XPEvent>()) == 1)
		#expect(try context.fetchCount(FetchDescriptor<FoodItem>()) == 1)
	}

	// MARK: Cache

	@Test func loggedFoodLoadsWithoutARequest() async throws {
		try food.log(product(), servings: 1)
		
		let found = try #require(await food.lookup("3017620422003").product)
		#expect(found.isCached)
		#expect(found.name == "Hazelnut spread")
		#expect(found.per100.energyKcal == 539)
		#expect(found.servingDescription == "15 g")
		#expect(loads.calls == 0)
	}
	
	@Test func twelveDigitCodeFindsItsCachedThirteenDigitForm() async throws {
		try food.log(product(barcode: "0123456789012"), servings: 1)
		
		let found = try #require(await food.lookup("123456789012").product)
		#expect(found.barcode == "0123456789012")
		#expect(loads.calls == 0)
	}
	
	@Test func unknownBarcodeAsksOpenFoodFacts() async {
		#expect(await food.lookup("4000000000000") == .notFound)
		#expect(loads.calls == 1)
	}
	
	// MARK: Days
	
	@Test func foodLoggedForAnEarlierDayCountsForThatDay() throws {
		let calendar = Calendar.current
		let today = calendar.startOfDay(for: .now)
		let yesterday = try #require(calendar.date(byAdding: .day, value: -1, to: today))
		
		try food.log(product(), servings: 1, at: FoodLogStore.entryDate(for: yesterday))
		try food.log(product(), servings: 1)
		
		let ids = Set(try context.fetch(FetchDescriptor<XPEvent>()).map(\.sourceID))
		#expect(ids == ["food-" + XPAwarder.dayKey(yesterday, calendar: calendar), "food-" + XPAwarder.dayKey(today, calendar: calendar)])
		#expect(progression.totalXP == 2 * XPAwarder.foodDayXP)
	}
	
	@Test func todaysFoodIsLoggedNowAndAnEarlierDayAtMidday() throws {
		var calendar = Calendar(identifier: .gregorian)
		calendar.timeZone = .gmt
		let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 10, day: 10, hour: 19, minute: 30)))
		let yesterday = try #require(calendar.date(from: DateComponents(year: 2026, month: 10, day: 9)))
		let midday = try #require(calendar.date(from: DateComponents(year: 2026, month: 10, day: 9, hour: 12)))
		
		#expect(FoodLogStore.entryDate(for: calendar.startOfDay(for: now), now: now, calendar: calendar) == now)
		#expect(FoodLogStore.entryDate(for: yesterday, now: now, calendar: calendar) == midday)
	}
	
	// MARK: Award
	
	@Test func foodDayEventIsOncePerDay() throws {
		var calendar = Calendar(identifier: .gregorian)
		calendar.timeZone = .gmt
		let date = try #require(calendar.date(from: DateComponents(year: 2026, month: 10, day: 10, hour: 13)))
		
		let event = try #require(XPAwarder.foodDayEvent(on: date, existing: [], calendar: calendar))
		#expect(event.sourceID == "food-2026-10-10")
		#expect(event.source == .foodDay)
		#expect(event.value == XPAwarder.foodDayXP)
		#expect(event.statKey == .will)
		#expect(event.timestamp == calendar.startOfDay(for: date))
		#expect(XPAwarder.foodDayEvent(on: date, existing: ["food-2026-10-10"], calendar: calendar) == nil)
	}
}
