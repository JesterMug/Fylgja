//
//  DemoHealthProvider.swift
//  Fylgja
//
//  Created by JesterMug on 4/10/2026.
//

import Foundation
import HealthKit

final class DemoHealthProvider: HealthDataProviding {
	static let anchorKey = "demo"
	static let demoMonths = 24
	
	static let demoHRV: Double = 52.0
	static let demoRHR: Double = 58.0
	
	private let seed: UInt64
	private let now: Date
	private let calendar: Calendar
	
	init(seed: UInt64 = 3178, now: Date = .now, calendar: Calendar = .current) {
		self.seed = seed
		self.now = now
		self.calendar = calendar
	}
	
	// MARK: - HealthDataProviding
	
	func requestAuthorization() async throws {}
	
	func newSamples(since anchors: [String : Data]) async throws -> HealthUpdate {
		
		guard anchors[Self.anchorKey] == nil else {
			return HealthUpdate(samples: [], anchors: anchors)
		}
		
		let samples = try await history(months: Self.demoMonths)
		
		var updatedAnchors = anchors
		updatedAnchors[Self.anchorKey] = Data([1])

		return HealthUpdate(samples: samples, anchors: updatedAnchors)
	}
	
	func history(months: Int) async throws -> [HealthSample] {
		var rng = SeededGenerator(seed: seed)
		var samples: [HealthSample] = []
		
		guard let start = calendar.date(byAdding: .month, value: -months, to: calendar.startOfDay(for: now)) else {
			return []
		}
		
		let end = calendar.startOfDay(for: now)

		var day = start

		while day < end {
			let weekday = calendar.component(.weekday, from: day)
			let age = calendar.dateComponents([.day], from: day, to: end).day ?? 0
			let quiet = (120..<141).contains(age)
			
			if !quiet {
				switch weekday {
				case 1: // Sunday - strength
					let minutes = Double.random(in: 42...58, using: &rng)
					samples.append(
						workout(
							on: day,
							hour: 10,
							minutes: minutes,
							type: .traditionalStrengthTraining,
							kcalPerMinute: Double.random(in: 5.5...7.0, using: &rng),
							rng: &rng
						)
					)

				case 3: // Tuesday - cardio
					let minutes = Double.random(in: 32...48, using: &rng)
					samples.append(
						workout(
							on: day,
							hour: 18,
							minutes: minutes,
							type: .running,
							kcalPerMinute: Double.random(in: 8.0...10.0, using: &rng),
							rng: &rng
						)
					)

				case 5: // Thursday - strength
					let minutes = Double.random(in: 38...55, using: &rng)
					samples.append(
						workout(
							on: day,
							hour: 18,
							minutes: minutes,
							type: .functionalStrengthTraining,
							kcalPerMinute: Double.random(in: 5.5...7.0, using: &rng),
							rng: &rng
						)
					)

				case 7: // Saturday - cardio
					let minutes = Double.random(in: 35...55, using: &rng)
					samples.append(
						workout(
							on: day,
							hour: 9,
							minutes: minutes,
							type: .cycling,
							kcalPerMinute: Double.random(in: 7.0...9.0, using: &rng),
							rng: &rng
						)
					)

				default:
					break
				}
			}

			// Sleep every night.
			if day > start {
				let sleepMinutes = Double.random(in: 390...510, using: &rng)
				samples.append(sleep(endingOn: day, wakeHour: Int.random(in: 6...8, using: &rng),
									 minutes: sleepMinutes, rng: &rng))
			}
			
			// Mindfulness on several days each week.
			if weekday == 2 || weekday == 4 || weekday == 6 {
				let minutes = Double.random(in: 8...24, using: &rng)
				samples.append(
					mindful(
						on: day,
						hour: Int.random(in: 7...21, using: &rng),
						minutes: minutes,
						rng: &rng
					)
				)
			}

			guard let next = calendar.date(byAdding: .day, value: 1, to: day) else {
				break
			}
			day = next
		}

		return samples.sorted { $0.start < $1.start }
	}
	
	func recoverySummary(days: Int) async throws -> RecoverySummary {
		RecoverySummary(averageHRV: DemoHealthProvider.demoHRV, averageRHR: DemoHealthProvider.demoRHR)
	}
	
	// MARK: - Sample Helpers
	
	private func workout(on day: Date, hour: Int, minutes: Double, type: HKWorkoutActivityType, kcalPerMinute: Double, rng: inout SeededGenerator) -> HealthSample {
		let end = time(hour, on: day)
		return HealthSample(id: UUID(using: &rng), kind: .workout, start: end.addingTimeInterval(-minutes * 60), end: end, value: minutes * kcalPerMinute, workoutType: type.rawValue)
	}
	
	private func sleep(endingOn day: Date, wakeHour: Int, minutes: Double, rng: inout SeededGenerator) -> HealthSample {
		let end = time(wakeHour, on: day)
		return HealthSample(id: UUID(using: &rng), kind: .sleep,
							start: end.addingTimeInterval(-minutes * 60), end: end,
							value: minutes, workoutType: nil)
	}
	
	private func mindful(on day: Date, hour: Int, minutes: Double, rng: inout SeededGenerator) -> HealthSample {
		let end = time(hour, on: day)
		return HealthSample(id: UUID(using: &rng), kind: .mindful,
							start: end.addingTimeInterval(-minutes * 60), end: end,
							value: minutes, workoutType: nil)
	}
	
	private func time(_ hour: Int, on day: Date) -> Date {
		calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
	}
}

extension UUID {
	init(using rng: inout SeededGenerator) {
		var bytes = [UInt8]()
		for _ in 0..<2 {
			withUnsafeBytes(of: rng.next().bigEndian) { bytes.append(contentsOf: $0) }
		}
		self.init(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
						 bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
	}
}

nonisolated struct SeededGenerator: RandomNumberGenerator {
	private var state: UInt64
 
	init(seed: UInt64) {
		state = seed
	}
 
	mutating func next() -> UInt64 {
		state &+= 0x9E37_79B9_7F4A_7C15
		var z = state
		z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
		z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
		return z ^ (z >> 31)
	}
}
