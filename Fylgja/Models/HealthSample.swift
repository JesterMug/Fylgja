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
	case hrv
	case restingHeartRate
	case mindful
}

struct HealthSample: Identifiable, Hashable, Sendable {
	let id: UUID
	let kind: HealthSampleKind
	let start: Date
	let end: Date
	let value: Double
	let workoutType: UInt?
}
