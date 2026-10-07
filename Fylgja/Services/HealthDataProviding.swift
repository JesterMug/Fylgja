//
//  HealthDataProviding.swift
//  Fylgja
//
//  Created by JesterMug on 29/9/2026.
//

import Foundation

protocol HealthDataProviding {
	func requestAuthorization() async throws
	func newSamples(since anchors: [String: Data]) async throws -> HealthUpdate
	func history(months: Int) async throws -> [HealthSample]
	func recoverySummary(days: Int) async throws -> RecoverySummary
}

struct HealthUpdate: Sendable {
	let samples: [HealthSample]
	let anchors: [String: Data]
}

struct RecoverySummary: Sendable {
	let averageHRV: Double? // ms
	let averageRHR: Double? // bpm
}
