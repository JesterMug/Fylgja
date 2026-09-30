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
}

struct HealthUpdate: Sendable {
	let samples: [HealthSample]
	let anchors: [String: Data]
}
