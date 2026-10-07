//
//  StatCalculatorTests.swift
//  FylgjaTests
//
//  Created by JesterMug on 30/9/2026.
//

import Testing
import Foundation
@testable import Fylgja

@MainActor
struct StatCalculatorTests {

	let now = Date()
	
	func event(_ stat: StatKey, _ source: XPSource, _ value: Int, daysAgo: Double) -> XPEvent {
		XPEvent(sourceID: UUID().uuidString, timestamp: now.addingTimeInterval(-daysAgo * 86_400),
				source: source, value: value, statKey: stat)
	}
	
	func daily(_ stat: StatKey, _ source: XPSource, _ value: Int) -> [XPEvent] {
		(0..<28).map { event(stat, source, value, daysAgo: Double($0)) }
	}
	
	let noRecovery = RecoverySummary(averageHRV: nil, averageRHR: nil)

	@Test func noEventsThenNoRecoveryData() async throws {
		let values = StatCalculator.values(events: [], recovery: noRecovery, now: now)
		#expect(values[.str] == 0)
		#expect(values[.agi] == 0)
		#expect(values[.will] == 0)
		#expect(values[.vit] == nil)
	}
	
	@Test func str1500XPTodayTo96Str() async throws {
		let event = event(.str, .workout, 1500, daysAgo: 0)
		let values = StatCalculator.values(events: [event], recovery: noRecovery, now: now)
		#expect(values[.str] == 96)
	}
	
	@Test func str1500XP14DaysAgoTo82Str() async throws {
		let event = event(.str, .workout, 1500, daysAgo: 14)
		let values = StatCalculator.values(events: [event], recovery: noRecovery, now: now)
		#expect(values[.str] == 82)
	}
	
	@Test func str1500XP29DaysAgoTo0Str() async throws {
		let event = event(.str, .workout, 1500, daysAgo: 29)
		let values = StatCalculator.values(events: [event], recovery: noRecovery, now: now)
		#expect(values[.str] == 0)
	}
	
	@Test func str1500XPTomorrowTo0Str() async throws {
		let event = event(.str, .workout, 1500, daysAgo: -1)
		let values = StatCalculator.values(events: [event], recovery: noRecovery, now: now)
		#expect(values[.str] == 0)
	}
	
	@Test func strWHOExpected() async throws {
		let values = StatCalculator.values(events: daily(.str, .workout, 19), recovery: noRecovery, now: now)
		#expect(values[.str] == 50)
	}
	
	@Test func agiWHOExpected() async throws {
		let values = StatCalculator.values(events: daily(.agi, .workout, 43), recovery: noRecovery, now: now)
		#expect(values[.agi] == 50)
	}
	
	@Test func HRV60RHR60NoVitXP99Vit() async throws {
		let recovery = RecoverySummary(averageHRV: 60, averageRHR: 60)
		let event = event(.vit, .sleep, 0, daysAgo: 0)
		let values = StatCalculator.values(events: [event], recovery: recovery, now: now)
		#expect(values[.vit] == 99)
	}
	
	@Test func HRVNilRHR0NoVitNilVit() async throws {
		let recovery = RecoverySummary(averageHRV: nil, averageRHR: 0)
		let event = event(.vit, .sleep, 0, daysAgo: 0)
		let values = StatCalculator.values(events: [event], recovery: recovery, now: now)
		#expect(values[.vit] == nil)
	}
}
