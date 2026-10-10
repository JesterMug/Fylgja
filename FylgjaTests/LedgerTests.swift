//
//  LedgerTests.swift
//  FylgjaTests
//
//  Created by JesterMug on 9/10/2026.
//

import Testing
import Foundation
@testable import Fylgja

@MainActor
struct LedgerTests {
	let calendar = Calendar(identifier: .gregorian)
	let today = Date(timeIntervalSince1970: 1_790_000_000)

	func day(_ daysAgo: Int) -> Date {
		let start = calendar.startOfDay(for: today)
		guard let date = calendar.date(byAdding: .day, value: -daysAgo, to: start) else {
			Issue.record("Couldn't step \(daysAgo) days back from \(start)")
			return start
		}
		return date
	}
	
	func strength(_ notes: [StimulusNote], daysAgo: Int) -> DayInput {
		var input = DayInput(day: day(daysAgo))
		input.raw[.str] = notes.reduce(0) { $0 + $1.raw }
		input.notes[.str] = notes
		input.qualifies.insert(.str)
		return input
	}
	
	func ledger(_ inputs: [DayInput]) throws -> [LedgerDay] {
		let result = try #require(StatEngine.replay(inputs, through: today, calendar: calendar)[.str])
		return Ledger.days(for: .str, result: result)
	}
	
	@Test func rowsAddUpToTheDaysGain() throws {
		let notes = [StimulusNote(title: "Strength training · 45 min", raw: 3),
					 StimulusNote(title: "HIIT · 20 min", raw: 2)]
		let days = try ledger([strength(notes, daysAgo: 0)])
		let today = try #require(days.first)
		let gain = StatEngine.softCap(5, cap: StatEngine.params(for: .str).softCap)

		#expect(today.rows.map(\.title) == ["Strength training · 45 min", "HIIT · 20 min"])
		#expect(abs(today.rows.reduce(0) { $0 + $1.change } - gain) < 0.000_001)
		#expect(abs(today.rows[0].change - gain * 0.6) < 0.000_001)
		#expect(abs(today.change - gain) < 0.000_001)
	}
	
	@Test func quietDaysInsideTheGracePeriodAreLeftOut() throws {
		let days = try ledger([strength([StimulusNote(title: "Strength training · 60 min", raw: 6)], daysAgo: 3)])
		#expect(days.count == 1)
		#expect(days.first?.day == day(3))
	}
	
	@Test func newestDayComesFirst() throws {
		let session = StimulusNote(title: "Strength training · 60 min", raw: 6)
		let days = try ledger([strength([session], daysAgo: 5), strength([session], daysAgo: 2)])
		#expect(days.map(\.day) == [day(2), day(5)])
	}
	
	@Test func fadingDayShowsTheDecayAndWhy() throws {
		let days = try ledger([strength([StimulusNote(title: "Strength training · 60 min", raw: 6)], daysAgo: 20)])
		let newest = try #require(days.first)
		let fade = try #require(newest.rows.last)
		
		#expect(newest.day == day(0))
		#expect(fade.kind == .fade)
		#expect(fade.title == "Fading")
		#expect(fade.detail == "20 days without a strength session")
		#expect(fade.change < 0)
		#expect(abs(newest.change - fade.change) < 0.000_001)
	}
	
	@Test func retrainingShowsTheBonus() throws {
		let session = StimulusNote(title: "Strength training · 60 min", raw: 6)
		let buildUp = (120...300).map { strength([session], daysAgo: $0) }
		let days = try ledger(buildUp + [strength([session], daysAgo: 0)])
		let row = try #require(days.first?.rows.first)
		#expect(row.working.hasSuffix("× 1.5"))
	}
	
	// MARK: Inputs below their minimum
	
	func shortNight(daysAgo: Int) -> DayInput {
		var input = DayInput(day: day(daysAgo))
		input.hadSleepData = true
		input.notes[.vit] = [StimulusNote(title: "Sleep · 4 h 30 min", detail: "Under 5 hours, so it earns nothing", raw: 0)]
		return input
	}
	
	@Test func shortNightIsShownWithNoChange() throws {
		let result = try #require(StatEngine.replay([shortNight(daysAgo: 0)], through: today, calendar: calendar)[.vit])
		let days = Ledger.days(for: .vit, result: result)
		let night = try #require(days.first)
		let row = try #require(night.rows.first)
		
		#expect(days.count == 1)
		#expect(night.rows.count == 1)
		#expect(row.kind == .noCredit)
		#expect(row.change == 0)
		#expect(row.working.isEmpty)
		#expect(night.change == 0)
	}
	
	@Test func shortNightOnAFadingDayKeepsBothRows() throws {
		var good = DayInput(day: day(10))
		good.raw[.vit] = 1.5
		good.notes[.vit] = [StimulusNote(title: "Sleep · 7 h 30 min", raw: 1.5)]
		good.qualifies.insert(.vit)
		good.hadSleepData = true
		
		let result = try #require(StatEngine.replay([good, shortNight(daysAgo: 0)], through: today, calendar: calendar)[.vit])
		let newest = try #require(Ledger.days(for: .vit, result: result).first)
		let fade = try #require(newest.rows.last)
		
		#expect(newest.day == day(0))
		#expect(newest.rows.map(\.kind) == [.noCredit, .fade])
		#expect(fade.detail == "10 days without a 6-hour night")
		#expect(abs(newest.change - fade.change) < 0.000_001)
	}
}
