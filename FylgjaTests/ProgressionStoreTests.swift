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
		var samples: [HealthSample] = []
		var healthDays: [HealthDay] = []
		
		func requestAuthorization() async throws {}
		func newSamples(since anchors: [String: Data]) async throws -> HealthUpdate {
			HealthUpdate(samples: samples, anchors: ["workout": Data([1])])
		}
		func days(from start: Date, to end: Date) async throws -> [HealthDay] { healthDays }
	}
	
	final class WideningHealth: HealthDataProviding {
		var workoutsAllowed = false
		var stepsAllowed = false
		let workout: HealthSample

		init(workout: HealthSample) {
			self.workout = workout
		}

		func requestAuthorization() async throws {}
		func newSamples(since anchors: [String: Data]) async throws -> HealthUpdate {
			HealthUpdate(samples: workoutsAllowed && anchors.isEmpty ? [workout] : [], anchors: ["workout": Data([1])])
		}
		func days(from start: Date, to end: Date) async throws -> [HealthDay] {
			stepsAllowed ? [HealthDay(day: Calendar.current.startOfDay(for: .now), steps: 4_000)] : []
		}
	}
	
	func makeContainer() throws -> ModelContainer {
		try ModelContainer(for: Schema(AppModel.models), configurations: ModelConfiguration(isStoredInMemoryOnly: true))
	}

	func thirtyMinuteWorkout() -> HealthSample {
		let end = Date()
		return HealthSample(id: UUID(), kind: .workout, start: end.addingTimeInterval(-30 * 60), end: end, value: 0, workoutType: nil)
	}
	
	@Test func syncingTwiceGivesOneRowAndSavesAnchors() async throws {
		let container = try makeContainer()
		let context = container.mainContext
		let store = ProgressionStore(context: context, health: FakeHealthProvider(samples: [thirtyMinuteWorkout()]))
		
		try PlayerSetup.createIfNeeded(in: context)
		await store.sync()
		await store.sync()
		
		#expect(store.lastSyncError == nil)
		#expect(try context.fetchCount(FetchDescriptor<XPEvent>()) == 1)
		#expect(try context.fetchCount(FetchDescriptor<SessionSignal>()) == 1)
		#expect(store.totalXP == 60)
		
		let profile = try #require(try context.fetch(FetchDescriptor<PlayerProfile>()).first)
		#expect(!profile.healthAnchors.isEmpty)
		#expect(profile.signalsThrough != nil)
	}
	
	@Test func aClosedNightIsStoredAndAwardedOnce() async throws {
		let container = try makeContainer()
		let context = container.mainContext
		let calendar = Calendar.current
		let twoDaysAgo = try #require(calendar.date(byAdding: .day, value: -2, to: calendar.startOfDay(for: .now)))
		let health = FakeHealthProvider(samples: [thirtyMinuteWorkout()], healthDays: [HealthDay(day: twoDaysAgo, sleepMinutes: 480)])
		let store = ProgressionStore(context: context, health: health)
		
		try PlayerSetup.createIfNeeded(in: context)
		await store.sync()
		await store.sync()
		
		#expect(store.lastSyncError == nil)
		#expect(try context.fetchCount(FetchDescriptor<DailySignal>()) == 1)
		#expect(try context.fetchCount(FetchDescriptor<XPEvent>()) == 2)
		#expect(store.totalXP == 108)
		#expect(store.vitAvailable)
		#expect(store.stats[.vit] != nil)
	}
	
	@Test func healthAllowedLaterIsReadFromTheStart() async throws {
		let container = try makeContainer()
		let context = container.mainContext
		let health = WideningHealth(workout: thirtyMinuteWorkout())
		let store = ProgressionStore(context: context, health: health)
		
		try PlayerSetup.createIfNeeded(in: context)
		await store.sync()
		health.workoutsAllowed = true
		await store.sync()
		
		#expect(store.lastSyncError == nil)
		#expect(store.totalXP == 60)
	}
	
	@Test func readingFromTheStartFindsWhatAnOldAnchorHid() async throws {
		let container = try makeContainer()
		let context = container.mainContext
		let health = WideningHealth(workout: thirtyMinuteWorkout())
		health.stepsAllowed = true
		let store = ProgressionStore(context: context, health: health)
		
		try PlayerSetup.createIfNeeded(in: context)
		await store.sync()
		health.workoutsAllowed = true
		await store.sync()
		#expect(store.totalXP == 0)
		
		await store.sync(fromStart: true)
		await store.sync(fromStart: true)
		#expect(store.lastSyncError == nil)
		#expect(store.totalXP == 60)
		#expect(try context.fetchCount(FetchDescriptor<SessionSignal>()) == 1)
		#expect(try context.fetchCount(FetchDescriptor<XPEvent>()) == 1)
	}
}
