//
//  HealthKitProvider.swift
//  Fylgja
//
//  Created by JesterMug on 29/9/2026.
//

import Foundation
import HealthKit

enum HealthKitError: LocalizedError {
	case unavailable
	
	var errorDescription: String? {
		switch self {
		case .unavailable: "Health Data is not available on this device."
		}
	}
}

final class HealthKitProvider: HealthDataProviding {
	private let store = HKHealthStore()
	private let calendar = Calendar.current
	
	private let readTypes: Set<HKObjectType> = [
		HKObjectType.workoutType(),
		HKQuantityType(.activeEnergyBurned),
		HKQuantityType(.heartRate),
		HKQuantityType(.physicalEffort),
		HKQuantityType(.distanceWalkingRunning),
		HKQuantityType(.distanceCycling),
		HKQuantityType(.distanceSwimming),
		HKQuantityType(.distanceRowing),
		HKQuantityType(.stepCount),
		HKQuantityType(.vo2Max),
		HKQuantityType(.heartRateVariabilitySDNN),
		HKQuantityType(.restingHeartRate),
		HKCategoryType(.sleepAnalysis),
		HKCategoryType(.mindfulSession),
		HKCharacteristicType(.dateOfBirth),
	]
	
	private let distanceTypes: [HKQuantityType] = [
		HKQuantityType(.distanceWalkingRunning),
		HKQuantityType(.distanceCycling),
		HKQuantityType(.distanceSwimming),
		HKQuantityType(.distanceRowing),
	]
	
	private let beatsPerMinute = HKUnit.count().unitDivided(by: .minute())
	private let metUnit = HKUnit.kilocalorie().unitDivided(by: HKUnit.gramUnit(with: .kilo).unitMultiplied(by: .hour()))
	private let vo2MaxUnit = HKUnit.literUnit(with: .milli).unitDivided(by: HKUnit.gramUnit(with: .kilo).unitMultiplied(by: .minute()))
	
	var isAvailable: Bool {
		HKHealthStore.isHealthDataAvailable()
	}
	
	func needsAuthorization() async -> Bool {
		guard isAvailable else { return false }
		let status = try? await store.statusForAuthorizationRequest(toShare: [], read: readTypes)
		return status == .shouldRequest
	}
	
	func requestAuthorization() async throws {
		guard HKHealthStore.isHealthDataAvailable() else {
			throw HealthKitError.unavailable
		}
		try await store.requestAuthorization(toShare: [], read: readTypes)
	}
	
	// MARK: Ledger samples
	
	func newSamples(since anchors: [String : Data]) async throws -> HealthUpdate {
		let window = HKQuery.predicateForSamples(withStart: HealthHistory.start(calendar: calendar), end: nil)
		var newAnchors: [String: Data] = [:]

		let workouts = try await fetch(.workout(window), key: HealthSampleKind.workout.rawValue, anchors: anchors)
		newAnchors[HealthSampleKind.workout.rawValue] = workouts.anchor

		let mindful = try await fetch(
			.categorySample(type: HKCategoryType(.mindfulSession), predicate: window),
			key: HealthSampleKind.mindful.rawValue,
			anchors: anchors
		)
		newAnchors[HealthSampleKind.mindful.rawValue] = mindful.anchor

		let samples = workouts.samples.map(sample(for:)) + mindful.samples.map { s in
			HealthSample(id: s.uuid, kind: .mindful, start: s.startDate, end: s.endDate,
						 value: s.endDate.timeIntervalSince(s.startDate) / 60, workoutType: nil)
		}
		return HealthUpdate(samples: samples, anchors: newAnchors)
	}
	
	private func sample(for workout: HKWorkout) -> HealthSample {
		let heartRate = workout.statistics(for: HKQuantityType(.heartRate))
		let distance = distanceTypes.lazy
			.compactMap { workout.statistics(for: $0)?.sumQuantity()?.doubleValue(for: .meter()) }
			.first
		return HealthSample(
			id: workout.uuid, kind: .workout, start: workout.startDate, end: workout.endDate,
			value: workout.statistics(for: HKQuantityType(.activeEnergyBurned))?.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? 0,
			workoutType: workout.workoutActivityType.rawValue,
			averageHeartRate: heartRate?.averageQuantity()?.doubleValue(for: beatsPerMinute),
			maxHeartRate: heartRate?.maximumQuantity()?.doubleValue(for: beatsPerMinute),
			mets: workout.statistics(for: HKQuantityType(.physicalEffort))?.averageQuantity()?.doubleValue(for: metUnit),
			distance: distance
		)
	}
	
	// MARK: Daily signals
	
	func days(from start: Date, to end: Date) async throws -> [HealthDay] {
		let first = calendar.startOfDay(for: start)
		let window = HKQuery.predicateForSamples(withStart: first, end: end)
		let sleepWindow = HKQuery.predicateForSamples(withStart: first.addingTimeInterval(-12 * 3_600), end: end)
		
		let asleepValues = Set(HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue))
		let sleep = try await HKSampleQueryDescriptor(
			predicates: [.categorySample(type: HKCategoryType(.sleepAnalysis), predicate: sleepWindow)],
			sortDescriptors: []
		).result(for: store)
		let mindful = try await HKSampleQueryDescriptor(
			predicates: [.categorySample(type: HKCategoryType(.mindfulSession), predicate: window)],
			sortDescriptors: []
		).result(for: store)
		
		let hrv = try await daily(.heartRateVariabilitySDNN, .discreteAverage, from: first, to: end) {
			$0.averageQuantity()?.doubleValue(for: .secondUnit(with: .milli))
		}
		let restingHeartRate = try await daily(.restingHeartRate, .discreteAverage, from: first, to: end) {
			$0.averageQuantity()?.doubleValue(for: beatsPerMinute)
		}
		let steps = try await daily(.stepCount, .cumulativeSum, from: first, to: end) {
			$0.sumQuantity()?.doubleValue(for: .count())
		}
		let vo2Max = try await daily(.vo2Max, .discreteMax, from: first, to: end) {
			$0.maximumQuantity()?.doubleValue(for: vo2MaxUnit)
		}
		
		return HealthDayBuilder.days(
			asleep: sleep.filter { asleepValues.contains($0.value) }.map { DateInterval(start: $0.startDate, end: $0.endDate) },
			mindful: mindful.map { DateInterval(start: $0.startDate, end: $0.endDate) },
			hrv: hrv, restingHeartRate: restingHeartRate, steps: steps, vo2Max: vo2Max,
			calendar: calendar
		).filter { $0.day >= first }
	}

	/// One value per day for a quantity type, keyed by the start of the day
	private func daily(_ identifier: HKQuantityTypeIdentifier, _ options: HKStatisticsOptions, from start: Date, to end: Date, value: (HKStatistics) -> Double?) async throws -> [Date: Double] {
		let descriptor = HKStatisticsCollectionQueryDescriptor( predicate: .quantitySample(type: HKQuantityType(identifier), predicate: HKQuery.predicateForSamples(withStart: start, end: end)), options: options, anchorDate: start, intervalComponents: DateComponents(day: 1)
		)
		
		do {
			let collection = try await descriptor.result(for: store)
			var values: [Date: Double] = [:]
			for statistics in collection.statistics() {
				if let v = value(statistics) {
					values[calendar.startOfDay(for: statistics.startDate)] = v
				}
			}
			return values
		} catch let error as HKError where error.code == .errorNoData {
			return [:]
		}
	}
	
	func dateOfBirth() -> Date? {
		guard let components = try? store.dateOfBirthComponents() else { return nil }
		return calendar.date(from: components)
	}
	
	// MARK: Anchored queries
	
	private func fetch<S: HKSample>(
		_ predicate: HKSamplePredicate<S>,
		key: String,
		anchors: [String: Data]
	) async throws -> (samples: [S], anchor: Data) {
		let saved = anchors[key].flatMap {
			try? NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: $0)
		}
		let descriptor = HKAnchoredObjectQueryDescriptor(predicates: [predicate], anchor: saved)
		let result = try await descriptor.result(for: store)
		let newAnchor = try NSKeyedArchiver.archivedData(withRootObject: result.newAnchor, requiringSecureCoding: true)
		
		return (result.addedSamples, newAnchor)
	}
}
