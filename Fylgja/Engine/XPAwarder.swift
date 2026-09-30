//
//  XPAwarder.swift
//  Fylgja
//
//  Created by JesterMug on 30/9/2026.
//

import Foundation

enum XPAwarder {
	static let workoutXpPerMinute = 2.0
	static let kcalPerMinuteForFullIntensity = 8.0
	static let sleepMinutesPerXP = 10.0
	static let mindfulXPPerMinute = 1.0
	
	static func events(for samples: [HealthSample], existing: Set<String>) -> [XPEvent] {
		var seen = existing
		var events: [XPEvent] = []
		
		for sample in samples {
			let id = sample.id.uuidString
			guard !seen.contains(id) else { continue }
			let minutes = sample.end.timeIntervalSince(sample.start) / 60
			guard minutes > 0 else { continue }
			
			let xp: Int
			let stat: StatKey
			let source: XPSource
			
			switch sample.kind {
			case .workout:
				let intensity = sample.value == 0 ? 1.0
				: min(max(sample.value / minutes / kcalPerMinuteForFullIntensity, 0.5), 1.5)
				xp = Int((minutes * workoutXpPerMinute * intensity).rounded())
				stat = WorkoutCategory.stat(for: sample.workoutType)
				source = .workout
			case .sleep:
				xp = Int((minutes / sleepMinutesPerXP).rounded())
				stat = .vit
				source = .sleep
			case .mindful:
				xp = Int((minutes * mindfulXPPerMinute).rounded())
				stat = .vit
				source = .mindful
			case .hrv, .restingHeartRate:
				continue
			}
			guard xp > 0 else { continue }
			events.append(XPEvent(sourceID: id, timestamp: sample.end, source: source, value: xp, statKey: stat, workoutType: sample.workoutType))
			seen.insert(id)
		}
		return events
	}
}
