//
//  StatState.swift
//  Fylgja
//
//  Created by JesterMug on 27/9/2026.
//

import Foundation
import SwiftData

@Model
final class StatState {
	@Attribute(.unique) var keyRaw: String
	private(set) var allTimePeak: Double
	var lastQualifyingInput: Date?
	var baseline: Double?
	var baselineSetAt: Date?
	
	var key: StatKey {
		get { StatKey(rawValue: keyRaw) ?? .str }
	}
	
	init(key: StatKey) {
		self.keyRaw = key.rawValue
		self.allTimePeak = 0
	}
	
	func updateStatPeak(value: Double) {
		allTimePeak = max(allTimePeak, value)
	}
}
