//
//  HealthDataProviding.swift
//  Fylgja
//
//  Created by JesterMug on 29/9/2026.
//

import Foundation

protocol HealthDataProviding {
	var isAvailable: Bool { get }
	func needsAuthorization() async -> Bool
	func requestAuthorization() async throws
	func newSamples(since anchors: [String: Data]) async throws -> HealthUpdate
	func days(from start: Date, to end: Date) async throws -> [HealthDay]
	func dateOfBirth() -> Date?
}

extension HealthDataProviding {
	
	var isAvailable: Bool { true }
	func needsAuthorization() async -> Bool { false }
	func dateOfBirth() -> Date? { nil }
}

struct HealthUpdate: Sendable {
	let samples: [HealthSample]
	let anchors: [String: Data]
}

struct HealthDay: Sendable, Equatable {
	let day: Date
	var sleepMinutes: Double? = nil
	var sleepMidpoint: Date? = nil
	var mindfulMinutes: Double = 0
	var hrv: Double? = nil
	var restingHeartRate: Double? = nil
	var steps: Double? = nil
	var vo2Max: Double? = nil
}

enum HealthHistory {
	static let years = 10

	static func start(before date: Date = .now, calendar: Calendar = .current) -> Date {
		calendar.date(byAdding: .year, value: -years, to: calendar.startOfDay(for: date)) ?? date
	}
}
