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
	
	@Test func eightHoursSleepGives48Vitality() async throws {
		let sleep = sample(.sleep, minutes: 480)
		let events = XPAwarder.events(for: [sleep], existing: [])
		#expect(events.count == 1)
		let event = try #require(events.first)
		#expect(event.statKey == .vit)
		#expect(event.value == 48)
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

	@Test func heartRateVariabilityGivesNoXP() {
		let hrv = sample(.hrv, minutes: 1, value: 55)
		#expect(XPAwarder.events(for: [hrv], existing: []).isEmpty)
	}

	@Test func restingHeartRateGivesNoXP() {
		let restingHeartRate = sample(.restingHeartRate, minutes: 1, value: 58)
		#expect(XPAwarder.events(for: [restingHeartRate], existing: []).isEmpty)
	}

	@Test func zeroLengthSampleIsIgnored() {
		let workout = sample(.workout, minutes: 0, type: HKWorkoutActivityType.running.rawValue)
		#expect(XPAwarder.events(for: [workout], existing: []).isEmpty)
	}

	@Test func sleepFragmentWorthZeroXPCreatesNoRow() {
		let fragment = sample(.sleep, minutes: 4)
		#expect(XPAwarder.events(for: [fragment], existing: []).isEmpty)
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
