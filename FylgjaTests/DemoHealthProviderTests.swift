//
//  DemoHealthProviderTests.swift
//  FylgjaTests
//
//  Created by JesterMug on 5/10/2026.
//

import Testing
import Foundation
@testable import Fylgja

@MainActor
struct DemoHealthProviderTests {
	
	let fixedNow = Date(timeIntervalSince1970: 1_790_000_000)
	
	@Test func sameSeedGivesTheSameYear() async throws {
		let first = try await DemoHealthProvider(seed: 1, now: fixedNow).history(months: 12)
		let second = try await DemoHealthProvider(seed: 1, now: fixedNow).history(months: 12)
		
		#expect(!first.isEmpty)
		#expect(first == second)
	}
	
	@Test func differentSeedGivesADifferentYear() async throws {
		let a = try await DemoHealthProvider(seed: 1, now: fixedNow).history(months: 12)
		let b = try await DemoHealthProvider(seed: 2, now: fixedNow).history(months: 12)
		
		#expect(!a.isEmpty)
		#expect(a != b)
	}
	
	@Test func newSamplesSendsTheYearOnlyOnce() async throws {
		let provider = DemoHealthProvider(seed: 1, now: fixedNow)
		let first = try await provider.newSamples(since: [:])
		let second = try await provider.newSamples(since: first.anchors)
		
		let expected = try await provider.history(months: DemoHealthProvider.demoMonths)
		#expect(!expected.isEmpty)
		#expect(first.samples == expected)
		#expect(second.samples.isEmpty)
	}
	
	@Test func historyStaysInsideItsWindow() async throws {
		let samples = try await DemoHealthProvider(seed: 1, now: fixedNow).history(months: 12)
		let windowStart = try #require(Calendar.current.date(byAdding: .month, value: -12, to: Calendar.current.startOfDay(for: fixedNow)))
		#expect(samples.allSatisfy { sample in
			sample.start >= windowStart &&
			sample.end <= fixedNow &&
			sample.end > sample.start
		})
	}
	
	@Test func sleepIsRealistic() async throws {
		let samples = try await DemoHealthProvider(seed: 1, now: fixedNow).history(months: 12)
		let nights = samples.filter { $0.kind == .sleep }
		
		#expect(nights.count >= 300)
		#expect(nights.count <= 370)
		#expect(nights.allSatisfy { sample in
			let hours = sample.value / 60.0
			return hours >= 4.0 && hours <= 10.0
		})
	}
	
	@Test func daysCarrySleepRecoveryAndSteps() async throws {
		let provider = DemoHealthProvider(seed: 1, now: fixedNow)
		let start = try #require(Calendar.current.date(byAdding: .day, value: -30, to: fixedNow))
		let days = try await provider.days(from: start, to: fixedNow)
		
		#expect(days.count >= 29)
		#expect(days.allSatisfy { $0.hrv != nil && $0.restingHeartRate != nil && $0.steps != nil })
		#expect(days.filter { $0.sleepMinutes != nil }.count >= 28)
		
		let again = try await provider.days(from: start, to: fixedNow)
		#expect(again == days)
	}
	
	@Test func workoutsFeedBothStrengthAndAgility() async throws {
		let samples = try await DemoHealthProvider(seed: 1, now: fixedNow).history(months: 12)
		let stats = Set(
			samples
				.filter { $0.kind == .workout }
				.map { WorkoutCategory.stat(for: $0.workoutType) }
		)
		
		#expect(stats.contains(.str))
		#expect(stats.contains(.agi))
	}
}
