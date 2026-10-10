//
//  StatEngineTests.swift
//  FylgjaTests
//
//  Created by JesterMug on 7/10/2026.
//

import Testing
import Foundation
@testable import Fylgja

@MainActor
struct StatEngineTests {
	let str = StatEngine.params(for: .str)
	let calendar = Calendar(identifier: .gregorian)
	let today = Date(timeIntervalSince1970: 1_790_000_000)
	
	func run(days: Int, raw: Double, params: StatParams) -> (value: Double, peak: Double) {
		var value = 0.0, peak = 0.0
		for _ in 0..<days {
			let r = StatEngine.step(value: value, peak: peak, raw: raw, daysSinceQualifying: 0, params: params)
			value = r.value; peak = max(peak, value)
		}
		return (value, peak)
	}
	
	func day(_ daysAgo: Int) -> Date {
		let start = calendar.startOfDay(for: today)
		guard let date = calendar.date(byAdding: .day, value: -daysAgo, to: start) else {
			Issue.record("Couldn't step \(daysAgo) days back from \(start)")
			return start
		}
		return date
	}
	
	func sampleInputs() -> [DayInput] {
		(0..<60).map { ago in
			var input = DayInput(day: day(ago))
			if ago.isMultiple(of: 2) {
				input.raw[.str] = 5
				input.qualifies.insert(.str)
			}
			input.raw[.vit] = 1.5
			input.qualifies.insert(.vit)
			input.hadSleepData = true
			return input
		}
	}
	
	// MARK: step
	
    @Test func softCapStartsAtZeroAndStaysUnderTheCap() async throws {
		#expect(StatEngine.softCap(0, cap: 10) == 0)
		#expect(StatEngine.softCap(24, cap: 10) < 10)
    }
	
	@Test func noCeiling() {
		#expect(run(days: 1_000, raw: 6, params: str).value > 300)
	}
	
	@Test func diminishingReturns() {
		let low = StatEngine.step(value: 50, peak: 50, raw: 6, daysSinceQualifying: 0, params: str)
		let high = StatEngine.step(value: 200, peak: 200, raw: 6, daysSinceQualifying: 0, params: str)
		#expect(high.gain < low.gain)
	}
	
	@Test func softCapLimitsOneHugeSession() {
		let r = StatEngine.step(value: 0, peak: 0, raw: 24, daysSinceQualifying: 0, params: str)
		#expect(r.gain < 10)
	}
	
	@Test func retrainingBonusBelowNinetyPercentOfPeak() {
		let returning = StatEngine.step(value: 80, peak: 100, raw: 5, daysSinceQualifying: 0, params: str)
		let normal = StatEngine.step(value: 80, peak: 80, raw: 5, daysSinceQualifying: 0, params: str)
		#expect(abs(returning.gain - 1.5 * normal.gain) < 0.000_001)
		
		let nearPeak = StatEngine.step(value: 95, peak: 100, raw: 5, daysSinceQualifying: 0, params: str)
		let atPeak = StatEngine.step(value: 95, peak: 95, raw: 5, daysSinceQualifying: 0, params: str)
		#expect(nearPeak.gain == atPeak.gain)
	}
	
	@Test func graceDaySevenNoDecayDayEightDecays() {
		let day7 = StatEngine.step(value: 100, peak: 100, raw: 0, daysSinceQualifying: 7, params: str)
		let day8 = StatEngine.step(value: 100, peak: 100, raw: 0, daysSinceQualifying: 8, params: str)
		#expect(!day7.decaying && day7.value == 100)
		#expect(day8.decaying && day8.value < 100)
	}
	
	@Test func floorAfterFourHundredIdleDays() {
		var (value, peak) = run(days: 365, raw: 6, params: str)
		peak = max(peak, value)
		for idle in 1...400 {
			value = StatEngine.step(value: value, peak: peak, raw: 0, daysSinceQualifying: idle, params: str).value
		}
		let floor = peak * 0.70
		#expect(value >= floor)
		#expect(value <= floor * 1.01)
	}
	
	// MARK: replay
	
	@Test func replayIsDeterministic() {
		let first = StatEngine.replay(sampleInputs(), through: today, calendar: calendar)
		let second = StatEngine.replay(sampleInputs(), through: today, calendar: calendar)
		for key in StatKey.allCases {
			#expect(first[key]?.value == second[key]?.value)
			#expect(first[key]?.peak == second[key]?.peak)
		}
	}
	
	@Test func replayIgnoresInputOrderAndFutureDays() {
		let ordered = StatEngine.replay(sampleInputs(), through: today, calendar: calendar)
		
		var tomorrow = DayInput(day: day(-1))
		tomorrow.raw[.str] = 50
		tomorrow.qualifies.insert(.str)
		let shuffled = StatEngine.replay(sampleInputs().shuffled() + [tomorrow], through: today, calendar: calendar)
		
		for key in StatKey.allCases {
			#expect(abs((ordered[key]?.value ?? 0) - (shuffled[key]?.value ?? 0)) < 0.000_001)
		}
	}
	
	@Test func emptyDaysStillDecay() {
		var workout = DayInput(day: day(30))
		workout.raw[.str] = 6
		workout.qualifies.insert(.str)
		let result = StatEngine.replay([workout], through: today, calendar: calendar)[.str]

		#expect(result?.history.count == 31)
		#expect(result?.history.last?.decaying == true)
		#expect((result?.value ?? 0) < (result?.peak ?? 0))
	}
	
	@Test func peakOnlyRises() {
		let history = StatEngine.replay(sampleInputs(), through: today, calendar: calendar)[.str]?.history ?? []
		#expect(!history.isEmpty)
		for (earlier, later) in zip(history, history.dropFirst()) {
			#expect(later.peak >= earlier.peak)
		}
	}
	
	// MARK: VIT availability
	
	@Test func noSleepMeansVitUnavailable() {
		var workout = DayInput(day: day(1))
		workout.raw[.str] = 4
		#expect(!StatEngine.vitAvailable([workout]))
		
		var night = DayInput(day: day(0))
		night.hadSleepData = true
		#expect(StatEngine.vitAvailable([workout, night]))
	}
}
