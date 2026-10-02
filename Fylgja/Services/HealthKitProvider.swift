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
	
	private let readTypes: Set<HKObjectType> = [
		HKObjectType.workoutType(),
		HKQuantityType(.activeEnergyBurned),
		HKQuantityType(.heartRateVariabilitySDNN),
		HKQuantityType(.restingHeartRate),
		HKCategoryType(.sleepAnalysis),
		HKCategoryType(.mindfulSession)
	]
	
	
	func requestAuthorization() async throws {
		guard HKHealthStore.isHealthDataAvailable() else {
			throw HealthKitError.unavailable
		}
		try await store.requestAuthorization(toShare: [], read: readTypes)
	}
	
	func newSamples(since anchors: [String : Data]) async throws -> HealthUpdate {
		let window = HKQuery.predicateForSamples(withStart: Calendar.current.date(byAdding: .month, value: -12, to: .now), end: nil)
		var samples: [HealthSample] = []
		var newAnchors = anchors
		
		// Workouts collection
		let workouts = try await fetch(
			.workout(window),
			key: HealthSampleKind.workout.rawValue,
			anchors: anchors
		)
		
		samples += workouts.samples.map { w in
			HealthSample(id: w.uuid, kind: .workout, start: w.startDate, end: w.endDate, value: w.statistics(for: HKQuantityType(.activeEnergyBurned))?.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? 0, workoutType: w.workoutActivityType.rawValue)
		}
		newAnchors[HealthSampleKind.workout.rawValue] = workouts.anchor
		
		// HRV collection
		let hrv = try await fetch(
			.quantitySample(type: HKQuantityType(.heartRateVariabilitySDNN), predicate: window),
			key: HealthSampleKind.hrv.rawValue,
			anchors: anchors
		)
		
		samples += hrv.samples.map { s in
			HealthSample(id: s.uuid, kind: .hrv, start: s.startDate, end: s.endDate, value: s.quantity.doubleValue(for: .secondUnit(with: .milli)), workoutType: nil)
		}
		newAnchors[HealthSampleKind.hrv.rawValue] = hrv.anchor
		
		// Resting Heart Rate collection
		let restingHeartRate = try await fetch(
			.quantitySample(type: HKQuantityType(.restingHeartRate), predicate: window),
			key: HealthSampleKind.restingHeartRate.rawValue,
			anchors: anchors
		)
		
		samples += restingHeartRate.samples.map { s in
			HealthSample(id: s.uuid, kind: .restingHeartRate, start: s.startDate, end: s.endDate, value: s.quantity.doubleValue(for: .count().unitDivided(by: .minute())), workoutType: nil)
		}
		newAnchors[HealthSampleKind.restingHeartRate.rawValue] = restingHeartRate.anchor
		
		// Sleep collection
		let sleep = try await fetch(
			.categorySample(type: HKCategoryType(.sleepAnalysis), predicate: window),
			key: HealthSampleKind.sleep.rawValue,
			anchors: anchors
		)
		
		samples += sleep.samples
			.filter { HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue).contains($0.value) }
			.map { s in
			HealthSample(id: s.uuid, kind: .sleep, start: s.startDate, end: s.endDate, value: s.endDate.timeIntervalSince(s.startDate)/60, workoutType: nil)
		}
		newAnchors[HealthSampleKind.sleep.rawValue] = sleep.anchor
		
		// Mindful Minutes collection
		let mindful = try await fetch(
			.categorySample(type: HKCategoryType(.mindfulSession), predicate: window),
			key: HealthSampleKind.mindful.rawValue,
			anchors: anchors
		)
		
		samples += mindful.samples.map { s in
			HealthSample(id: s.uuid, kind: .mindful, start: s.startDate, end: s.endDate, value: s.endDate.timeIntervalSince(s.startDate)/60, workoutType: nil)
		}
		newAnchors[HealthSampleKind.mindful.rawValue] = mindful.anchor
		
		return HealthUpdate(samples: samples, anchors: newAnchors)
	}
	
	func history(months: Int) async throws -> [HealthSample] {
		[]
	}
	
	func recoverySummary(days: Int) async throws -> RecoverySummary {
		let start = Calendar.current.date(byAdding: .day, value: -days, to: .now)
		let window = HKQuery.predicateForSamples(withStart: start, end: .now)
		
		let hrvQuery = HKStatisticsQueryDescriptor(predicate: .quantitySample(type: HKQuantityType(.heartRateVariabilitySDNN), predicate: window), options: .discreteAverage)
		let hrv = try await hrvQuery.result(for: store)?.averageQuantity()?.doubleValue(for: .secondUnit(with: .milli))
		
		let rhrQuery = HKStatisticsQueryDescriptor(predicate: .quantitySample(type: HKQuantityType(.restingHeartRate), predicate: window), options: .discreteAverage)
		let rhr = try await rhrQuery.result(for: store)?.averageQuantity()?.doubleValue(for: .count().unitDivided(by: .minute()))
		
		return RecoverySummary(averageHRV: hrv, averageRHR: rhr)
	}
	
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
