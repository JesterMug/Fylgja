//
//  HealthSample.swift
//  Fylgja
//
//  Created by JesterMug on 29/9/2026.
//

import Foundation

enum HealthSampleKind: String {
	case workout			// value = active energy, kcal
	case sleep				// value = minutes asleep
	case mindful			// value = minutes
}

struct HealthSample: Identifiable, Hashable, Sendable {
	let id: UUID
	let kind: HealthSampleKind
	let start: Date
	let end: Date
	let value: Double
	let workoutType: UInt?
	
	// workouts only
	let averageHeartRate: Double?
	let maxHeartRate: Double?
	let mets: Double?
	let distance: Double?
	
	init(id: UUID, kind: HealthSampleKind, start: Date, end: Date, value: Double, workoutType: UInt?,
		 averageHeartRate: Double? = nil, maxHeartRate: Double? = nil, mets: Double? = nil, distance: Double? = nil) {
		self.id = id
		self.kind = kind
		self.start = start
		self.end = end
		self.value = value
		self.workoutType = workoutType
		self.averageHeartRate = averageHeartRate
		self.maxHeartRate = maxHeartRate
		self.mets = mets
		self.distance = distance
	}
}
