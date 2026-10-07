//
//  HealthDayBuilderTests.swift
//  FylgjaTests
//
//  Created by JesterMug on 7/10/2026.
//

import Testing
import Foundation
@testable import Fylgja

@MainActor
struct HealthDayBuilderTests {
	let calendar = Calendar(identifier: .gregorian)
	let morning = Calendar(identifier: .gregorian).startOfDay(for: Date(timeIntervalSince1970: 1_790_000_000))
	
	func at(_ hours: Double) -> Date {
		morning.addingTimeInterval(hours * 3_600)
	}
	
	@Test func overlappingSourcesAreCountedOnce() throws {
		let days = HealthDayBuilder.days(asleep: [DateInterval(start: at(-1), end: at(7)), DateInterval(start: at(1), end: at(5))], calendar: calendar)
		let night = try #require(days.first)
		#expect(days.count == 1)
		#expect(night.day == morning)
		#expect(night.sleepMinutes == 480)
		#expect(night.sleepMidpoint == at(3))
	}
	
	@Test func eveningSleepBelongsToTheNextMorning() {
		let nap = DateInterval(start: at(14), end: at(14.5))
		let night = DateInterval(start: at(22), end: at(30))
		let days = HealthDayBuilder.days(asleep: [nap, night], calendar: calendar)
		#expect(days.map(\.day) == [morning, at(24)])
		#expect(days.map(\.sleepMinutes) == [30, 480])
	}
	
	@Test func mindfulSessionsAreMergedByDay() throws {
		let days = HealthDayBuilder.days(asleep: [], mindful: [DateInterval(start: at(8), end: at(8.25)), DateInterval(start: at(8.1), end: at(8.3))], calendar: calendar)
		let today = try #require(days.first)
		#expect(abs(today.mindfulMinutes - 18) < 0.000_001)
		#expect(today.sleepMinutes == nil)
	}
}
