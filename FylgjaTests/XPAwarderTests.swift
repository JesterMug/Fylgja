//
//  XPAwarderTests.swift
//  FylgjaTests
//
//  Created by JesterMug on 30/9/2026.
//

import Foundation
import HealthKit
import Testing
@testable import Fylgja

@MainActor
struct XPAwarderTests {
	
	func sample(_ kind: HealthSampleKind, minutes: Double, value: Double = 0,
				type: UInt? = nil, id: UUID = UUID()) -> HealthSample {
		let end = Date()
		return HealthSample(id: id, kind: kind, start: end.addingTimeInterval(-minutes * 60),
							end: end, value: value, workoutType: type)
	}

	@Test func strengthWorkoutGoesToStrength() async throws {
		let workout = sample(.workout, minutes: 30, type: HKWorkoutActivityType.traditionalStrengthTraining.rawValue)
		let events = XPAwarder.events(for: [workout], existing: [])
		#expect(events.count == 1)
		let event = try #require(events.first)
		#expect(event.statKey == .str)
		#expect(event.value == 60)
		#expect(event.sourceID == workout.id.uuidString)
	}

	@Test func runningWorkoutGoesToAgility() async throws {
		let workout = sample(.workout, minutes: 30, type: HKWorkoutActivityType.running.rawValue)
		let events = XPAwarder.events(for: [workout], existing: [])
		#expect(events.count == 1)
		let event = try #require(events.first)
		#expect(event.statKey == .agi)
		#expect(event.value == 60)
		#expect(event.sourceID == workout.id.uuidString)
	}
	
	@Test func sleepSamplesAreAwardedPerNightNotPerSample() {
		let sleep = sample(.sleep, minutes: 480)
		#expect(XPAwarder.events(for: [sleep], existing: []).isEmpty)
	}

	@Test func sameSampleTwiceGivesOneRow() async throws {
		let workout = sample(.workout, minutes: 30, type: HKWorkoutActivityType.traditionalStrengthTraining.rawValue)
		let events = XPAwarder.events(for: [workout, workout], existing: [])
		#expect(events.count == 1)
		let event = try #require(events.first)
		#expect(event.statKey == .str)
		#expect(event.value == 60)
		#expect(event.sourceID == workout.id.uuidString)
	}
	
	@Test func sampleAlreadyInLedgerGivesNoXP() {
		let workout = sample(.workout, minutes: 30, type: HKWorkoutActivityType.running.rawValue)
		let events = XPAwarder.events(for: [workout], existing: [workout.id.uuidString])
		#expect(events.isEmpty)
	}

	@Test func zeroLengthSampleIsIgnored() {
		let workout = sample(.workout, minutes: 0, type: HKWorkoutActivityType.running.rawValue)
		#expect(XPAwarder.events(for: [workout], existing: []).isEmpty)
	}

	// MARK: Nights and pillar days

	let calendar = Calendar(identifier: .gregorian)

	func night(minutes: Double) throws -> DailySignal {
		let day = try #require(calendar.date(from: DateComponents(year: 2026, month: 10, day: 7)))
		return DailySignal(HealthDay(day: day, sleepMinutes: minutes))
	}

	@Test func eightHourNightGives48XPOnceItCloses() throws {
		let signal = try night(minutes: 480)
		let morning = signal.day.addingTimeInterval(9 * 3_600)
		#expect(XPAwarder.nightEvents(for: [signal], existing: [], now: morning, calendar: calendar).isEmpty)

		let afternoon = signal.day.addingTimeInterval(13 * 3_600)
		let event = try #require(XPAwarder.nightEvents(for: [signal], existing: [], now: afternoon, calendar: calendar).first)
		#expect(event.value == 48)
		#expect(event.statKey == .vit)
		#expect(event.source == .sleep)
		#expect(event.sourceID == "sleep-2026-10-07")
	}

	@Test func nightAlreadyInLedgerGivesNoXP() throws {
		let signal = try night(minutes: 480)
		let later = signal.day.addingTimeInterval(2 * 86_400)
		#expect(XPAwarder.nightEvents(for: [signal], existing: ["sleep-2026-10-07"], now: later, calendar: calendar).isEmpty)
	}

	@Test func sleepFragmentWorthZeroXPCreatesNoRow() throws {
		let signal = try night(minutes: 4)
		let later = signal.day.addingTimeInterval(2 * 86_400)
		#expect(XPAwarder.nightEvents(for: [signal], existing: [], now: later, calendar: calendar).isEmpty)
	}
	
	@Test func nightUnderFiveHoursGivesNoXP() throws {
		let short = try night(minutes: 299)
		let later = short.day.addingTimeInterval(2 * 86_400)
		#expect(XPAwarder.nightEvents(for: [short], existing: [], now: later, calendar: calendar).isEmpty)
		
		let enough = try night(minutes: 300)
		let event = try #require(XPAwarder.nightEvents(for: [enough], existing: [], now: later, calendar: calendar).first)
		#expect(event.value == 30)
	}
	
	@Test func sleepPastNineHoursAddsNoXP() throws {
		let long = try night(minutes: 720)
		let later = long.day.addingTimeInterval(2 * 86_400)
		let event = try #require(XPAwarder.nightEvents(for: [long], existing: [], now: later, calendar: calendar).first)
		#expect(event.value == 54)
	}
	
	@Test func twoPillarDayGivesTwentyXPOnce() throws {
		let day = try #require(calendar.date(from: DateComponents(year: 2026, month: 10, day: 7)))
		var pillarDay = DayInput(day: day)
		pillarDay.pillars = 2
		var oneOnly = DayInput(day: day.addingTimeInterval(86_400))
		oneOnly.pillars = 1

		let events = XPAwarder.pillarEvents(for: [pillarDay, oneOnly], existing: [], calendar: calendar)
		let event = try #require(events.first)
		#expect(events.count == 1)
		#expect(event.value == 20)
		#expect(event.statKey == .will)
		#expect(event.source == .consistency)
		#expect(XPAwarder.pillarEvents(for: [pillarDay], existing: [event.sourceID], calendar: calendar).isEmpty)
	}

	@Test func tenMindfulMinutesGiveTenVitality() throws {
		let session = sample(.mindful, minutes: 10)
		let events = XPAwarder.events(for: [session], existing: [])
		#expect(events.count == 1)
		let event = try #require(events.first)
		#expect(event.statKey == .vit)
		#expect(event.source == .mindful)
		#expect(event.value == 10)
	}

	@Test func eightKcalPerMinuteIsFullIntensity() throws {
		let workout = sample(.workout, minutes: 30, value: 240, type: HKWorkoutActivityType.running.rawValue)
		let event = try #require(XPAwarder.events(for: [workout], existing: []).first)
		#expect(event.value == 60)
	}

	@Test func intensityIsCappedAtOneAndAHalf() throws {
		let workout = sample(.workout, minutes: 30, value: 480, type: HKWorkoutActivityType.running.rawValue)
		let event = try #require(XPAwarder.events(for: [workout], existing: []).first)
		#expect(event.value == 90)
	}

	@Test func intensityHasAFloorOfOneHalf() throws {
		let workout = sample(.workout, minutes: 30, value: 60, type: HKWorkoutActivityType.running.rawValue)
		let event = try #require(XPAwarder.events(for: [workout], existing: []).first)
		#expect(event.value == 30)
	}

	@Test func workoutRowKeepsItsWorkoutTypeAndEndTime() throws {
		let workout = sample(.workout, minutes: 30, type: HKWorkoutActivityType.cycling.rawValue)
		let event = try #require(XPAwarder.events(for: [workout], existing: []).first)
		#expect(event.workoutType == HKWorkoutActivityType.cycling.rawValue)
		#expect(event.timestamp == workout.end)
		#expect(event.source == .workout)
	}
}
