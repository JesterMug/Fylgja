//
//  XPEvent.swift
//  Fylgja
//
//  Created by JesterMug on 27/9/2026.
//

import Foundation
import SwiftData

enum XPSource: String, Codable, CaseIterable {
	case workout
	case sleep
	case mindful
	case foodDay
	case consistency
}

@Model
final class XPEvent {
	@Attribute(.unique) var sourceID: String
	var timestamp: Date
	var sourceRaw: String
	var value: Int
	var statKeyRaw: String
	var workoutType: UInt?
	
	var source: XPSource {
		get { XPSource(rawValue: sourceRaw) ?? .workout }
		set { sourceRaw = newValue.rawValue }
	}
	
	var statKey: StatKey {
		get { StatKey(rawValue: statKeyRaw) ?? .str }
		set { statKeyRaw = newValue.rawValue }
	}
	
	init(sourceID: String, timestamp: Date, source: XPSource, value: Int, statKey: StatKey, workoutType: UInt? = nil) {
		self.sourceID = sourceID
		self.timestamp = timestamp
		self.sourceRaw = source.rawValue
		self.value = value
		self.statKeyRaw = statKey.rawValue
		self.workoutType = workoutType
	}
}
