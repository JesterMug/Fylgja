//
//  DailySignal.swift
//  Fylgja
//
//  Created by JesterMug on 5/10/2026.
//

import Foundation
import SwiftData

@Model
final class DailySignal {
	@Attribute(.unique) var day: Date
	var sleepMinutes: Double?
	var sleepMidpoint: Date?
	var mindfulMinutes: Double = 0
	var hrv: Double?
	var restingHeartRate: Double?
	var steps: Double?
	var vo2Max: Double?
	
	init(_ health: HealthDay) {
		self.day = health.day
		self.sleepMinutes = health.sleepMinutes
		self.sleepMidpoint = health.sleepMidpoint
		self.mindfulMinutes = health.mindfulMinutes
		self.hrv = health.hrv
		self.restingHeartRate = health.restingHeartRate
		self.steps = health.steps
		self.vo2Max = health.vo2Max
	}
	
	/// A later sync re-reads recent days
	func update(from health: HealthDay) {
		sleepMinutes = health.sleepMinutes
		sleepMidpoint = health.sleepMidpoint
		mindfulMinutes = health.mindfulMinutes
		hrv = health.hrv
		restingHeartRate = health.restingHeartRate
		steps = health.steps
		vo2Max = health.vo2Max
	}
}
