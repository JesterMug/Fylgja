//
//  SignalBuilderTests.swift
//  FylgjaTests
//
//  Created by JesterMug on 7/10/2026.
//

import Testing
import Foundation
import HealthKit
@testable import Fylgja

@MainActor
struct SignalBuilderTests {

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
	
	func session(_ type: HKWorkoutActivityType, minutes: Double, kcal: Double = 0, averageHR: Double? = nil, mets: Double? = nil, metres: Double? = nil, daysAgo: Int = 0) -> SessionSignal {
		let end = day(daysAgo).addingTimeInterval(18 * 3_600)
		return SessionSignal(sample: HealthSample(
			id: UUID(), kind: .workout, start: end.addingTimeInterval(-minutes * 60), end: end,
			value: kcal, workoutType: type.rawValue, averageHeartRate: averageHR, mets: mets, distance: metres))
	}
	
	func signal(daysAgo: Int = 0, sleepHours: Double? = nil, midpointHour: Double = 3, mindful: Double = 0, hrv: Double? = nil, resting: Double? = nil, steps: Double? = nil, vo2Max: Double? = nil) -> DailySignal {
		let date = day(daysAgo)
		return DailySignal(HealthDay(
			day: date,
			sleepMinutes: sleepHours.map { $0 * 60 },
			sleepMidpoint: sleepHours == nil ? nil : date.addingTimeInterval(midpointHour * 3_600),
			mindfulMinutes: mindful, hrv: hrv, restingHeartRate: resting, steps: steps, vo2Max: vo2Max))
	}
	
	func build(sessions: [SessionSignal] = [], days: [DailySignal] = [], food: Set<Date> = [],
			   dateOfBirth: Date? = nil) -> [DayInput] {
		SignalBuilder.build(sessions: sessions, days: days, foodDays: food, dateOfBirth: dateOfBirth, calendar: calendar)
	}
	
	func on(_ inputs: [DayInput], daysAgo: Int = 0) -> DayInput? {
		inputs.first { $0.day == day(daysAgo) }
	}
	
	func near(_ value: Double?, _ expected: Double) -> Bool {
		abs((value ?? .nan) - expected) < 0.000_001
	}
	
	// MARK: Workouts
	
	@Test func strengthIsMinutesOverTenTimesEffort() async throws {
		let input = try #require(on(build(sessions: [session(.traditionalStrengthTraining, minutes: 60)])))
		#expect(near(input.raw[.str], 6))
		#expect(input.raw[.agi] == nil)
		#expect(input.qualifies.contains(.str))
		#expect(input.notes[.str]?.count == 1)
	}
	
	@Test func shortSessionDoesNotQualify() throws {
		let input = try #require(on(build(sessions: [session(.traditionalStrengthTraining, minutes: 15)])))
		#expect(near(input.raw[.str], 1.5))
		#expect(!input.qualifies.contains(.str))
	}
	
	@Test func effortAveragesWhateverWasRecorded() throws {
		let input = try #require(on(build(sessions: [session(.running, minutes: 30, kcal: 360, mets: 3)])))
		#expect(near(input.raw[.agi], 3))
	}
	
	@Test func effortIsClampedToOneAndAHalf() throws {
		let input = try #require(on(build(sessions: [session(.running, minutes: 30, kcal: 600)])))
		#expect(near(input.raw[.agi], 4.5))
	}
	
	@Test func heartRateReserveUsesAgeUntilThereAreEnoughWorkouts() throws {
		let born = try #require(calendar.date(byAdding: .year, value: -40, to: day(30)))
		let inputs = build(sessions: [session(.traditionalStrengthTraining, minutes: 60, averageHR: 150)], days: [signal(resting: 60)], dateOfBirth: born)
		#expect(near(on(inputs)?.raw[.str], 7.5))
	}
	
	@Test func paceComparesWithFiveEarlierSessions() throws {
		let earlier = (1...5).map { session(.running, minutes: 30, metres: 5_400, daysAgo: $0) }
		let fast = session(.running, minutes: 30, metres: 6_480)
		#expect(near(on(build(sessions: earlier + [fast]))?.raw[.agi], 3.6))
		
		let fewer = Array(earlier.prefix(4))
		#expect(near(on(build(sessions: fewer + [fast]))?.raw[.agi], 3))
	}
	
	@Test func mixedSessionsCountHalfTowardEach() throws {
		let input = try #require(on(build(sessions: [session(.highIntensityIntervalTraining, minutes: 40)])))
		#expect(near(input.raw[.str], 2))
		#expect(near(input.raw[.agi], 2))
		#expect(input.qualifies.isSuperset(of: [.str, .agi]))
	}
	
	// MARK: Steps and VO2 Max
	
	@Test func stepsAboveFiveThousandCount() throws {
		let walk = try #require(on(build(days: [signal(steps: 9_000)])))
		#expect(near(walk.raw[.agi], 0.6))
		#expect(walk.qualifies.contains(.agi))
		
		let short = try #require(on(build(days: [signal(steps: 6_000)])))
		#expect(near(short.raw[.agi], 0.15))
		#expect(!short.qualifies.contains(.agi))
		
		#expect(near(on(build(days: [signal(steps: 20_000)]))?.raw[.agi], 1.5))
	}
	
	@Test func vo2MaxAboveYourBestCounts() {
		let inputs = build(days: [signal(daysAgo: 10, vo2Max: 45), signal(vo2Max: 46.5)])
		#expect(near(on(inputs)?.raw[.agi], 6))
		#expect(on(inputs, daysAgo: 10)?.raw[.agi] == nil)
	}
	
	// MARK: Sleep and recovery

	@Test func sevenAndAHalfHoursOfSleepGivesFullVIT() throws {
		let input = try #require(on(build(days: [signal(sleepHours: 7.5)])))
		#expect(near(input.raw[.vit], 1.5))
		#expect(input.qualifies.contains(.vit))
		#expect(input.hadSleepData)
	}
	
	@Test func nightUnderFiveHoursEarnsNoVIT() throws {
		let input = try #require(on(build(days: [signal(sleepHours: 4.5)])))
		#expect(input.raw[.vit] == nil)
		let note = try #require(input.notes[.vit]?.first)
		#expect(input.notes[.vit]?.count == 1)
		#expect(note.raw == 0)
		#expect(note.detail == "Under 5 hours, so it earns nothing")
		#expect(!input.qualifies.contains(.vit))
		#expect(input.hadSleepData)
	}
	
	@Test func sixHourNightEarnsPartOfTheCreditAndQualifies() throws {
		let input = try #require(on(build(days: [signal(sleepHours: 6)])))
		#expect(near(input.raw[.vit], 0.6))
		#expect(input.qualifies.contains(.vit))
	}
	
	@Test func sleepCreditStopsRisingAfterSevenAndThreeQuarterHours() throws {
		let input = try #require(on(build(days: [signal(sleepHours: 9)])))
		#expect(near(input.raw[.vit], 1.65))
	}
	
	@Test func lateNightCostsConsistency() {
		let usual = (1...14).map { signal(daysAgo: $0, sleepHours: 7.5, midpointHour: 3) }
		let inputs = build(days: usual + [signal(sleepHours: 7.5, midpointHour: 4.5)])
		#expect(near(on(inputs)?.raw[.vit], 0.75))
	}
	
	@Test func betterHRVThanUsualRaisesRecovery() {
		let usual = (1...14).map { signal(daysAgo: $0, hrv: 50) }
		#expect(near(on(build(days: usual + [signal(sleepHours: 7.5, hrv: 60)]))?.raw[.vit], 1.8))
		
		let tooFew = Array(usual.prefix(13))
		#expect(near(on(build(days: tooFew + [signal(sleepHours: 7.5, hrv: 60)]))?.raw[.vit], 1.5))
	}
	
	@Test func mindfulMinutesAddUpToHalfAPoint() throws {
		let input = try #require(on(build(days: [signal(mindful: 20)])))
		#expect(near(input.raw[.vit], 0.5))
		#expect(!input.hadSleepData)
	}
	
	// MARK: WILL

	@Test func trainingAndRecoveryMakeAWillDayWithAStreak() {
		let inputs = build(sessions: [session(.traditionalStrengthTraining, minutes: 30, daysAgo: 1), session(.running, minutes: 30)], days: [signal(daysAgo: 1, sleepHours: 7.5), signal(sleepHours: 7.5)])
		#expect(near(on(inputs, daysAgo: 1)?.raw[.will], 1.4 * (1 + 1.0 / 56)))
		#expect(near(on(inputs)?.raw[.will], 1.4 * (1 + 2.0 / 56)))
		#expect(on(inputs)?.pillars == 2)
		#expect(on(inputs)?.qualifies.contains(.will) == true)
	}
	
	@Test func foodCountsAsAPillar() {
		let inputs = build(sessions: [session(.running, minutes: 30)], food: [day(0)])
		#expect(near(on(inputs)?.raw[.will], 1.4 * (1 + 1.0 / 56)))
	}
	
	@Test func threePillarsEarnMore() {
		let inputs = build(sessions: [session(.running, minutes: 30)], days: [signal(sleepHours: 7.5)], food: [day(0)])
		#expect(on(inputs)?.pillars == 3)
		#expect(near(on(inputs)?.raw[.will], 2.1 * (1 + 1.0 / 56)))
	}
	
	@Test func workoutUnderTenMinutesIsNotTheTrainingPillar() {
		let inputs = build(sessions: [session(.traditionalStrengthTraining, minutes: 5)], days: [signal(sleepHours: 7.5)])
		#expect(on(inputs)?.pillars == 1)
		#expect(on(inputs)?.raw[.will] == nil)
	}
}
