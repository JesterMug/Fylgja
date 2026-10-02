//
//  ProgressionStoreTests.swift
//  FylgjaTests
//
//  Created by JesterMug on 30/9/2026.
//

import Testing
@testable import Fylgja
import Foundation
import SwiftData

@MainActor
struct ProgressionStoreTests {
	
	struct FakeHealthProvider: HealthDataProviding {
		
		var recovery = RecoverySummary(averageHRV: nil, averageRHR: nil)
		func recoverySummary(days: Int) async throws -> RecoverySummary { recovery }
		
		let samples: [HealthSample]
		func requestAuthorization() async throws {}
		func newSamples(since anchors: [String: Data]) async throws -> HealthUpdate {
			HealthUpdate(samples: samples, anchors: ["workout": Data([1])])
		}
		func history(months: Int) async throws -> [HealthSample] { [] }
	}

	@Test func syncingTwiceGivesOneRowAndSavesAnchors() async throws {
		let config = ModelConfiguration(isStoredInMemoryOnly: true)
		let container = try ModelContainer(for: PlayerProfile.self, Achievement.self,
			AssessmentResult.self, FoodEntry.self, FoodItem.self, Quest.self,
			Skill.self, StatState.self, XPEvent.self, configurations: config)
		let context = container.mainContext
		let end = Date()
		let workout = HealthSample(id: UUID(), kind: .workout,
								   start: end.addingTimeInterval(-30 * 60), end: end,
								   value: 0, workoutType: nil)
		let store = ProgressionStore(context: context,
									 health: FakeHealthProvider(samples: [workout]))

		try PlayerSetup.createIfNeeded(in: context)
		await store.sync()
		await store.sync()
		
		#expect(store.lastSyncError == nil)
		#expect(try context.fetchCount(FetchDescriptor<XPEvent>()) == 1)
		#expect(store.totalXP == 60)
		
		let profile = try #require(try context.fetch(FetchDescriptor<PlayerProfile>()).first)
		#expect(!profile.healthAnchors.isEmpty)
	}
}
