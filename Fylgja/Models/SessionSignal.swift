//
//  SessionSignal.swift
//  Fylgja
//
//  Created by JesterMug on 5/10/2026.
//

import Foundation
import SwiftData

@Model
final class SessionSignal {
	@Attribute(.unique) var workoutID: String
	var start: Date
	var end: Date
	var workoutType: UInt?
	var energy: Double
	var averageHeartRate: Double?
	var maxHeartRate: Double?
	var mets: Double?
	var distance: Double?
	
	init(sample: HealthSample) {
		self.workoutID = sample.id.uuidString
		self.start = sample.start
		self.end = sample.end
		self.workoutType = sample.workoutType
		self.energy = sample.value
		self.averageHeartRate = sample.averageHeartRate
		self.maxHeartRate = sample.maxHeartRate
		self.mets = sample.mets
		self.distance = sample.distance
	}
	
	var minutes: Double {
		end.timeIntervalSince(start) / 60
	}
	
	var speed: Double? {
		guard let distance, distance > 0, minutes > 0 else { return nil }
		return distance / (minutes * 60)
	}
}
