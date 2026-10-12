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
	/// nights under 5 hours of sleep earn no xp, and sleep above 9 earns no extra xp
	static let sleepCountedMinutes = (SignalBuilder.sleepMinimumHours * 60)...540.0
	static let mindfulXPPerMinute = 1.0
	static let pillarDayXP = 20
	static let foodDayXP = 15
	static let nightClosesAtHour = 12
	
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
			case .mindful:
				xp = Int((minutes * mindfulXPPerMinute).rounded())
				stat = .vit
				source = .mindful
			case .sleep:
				continue
			}
			guard xp > 0 else { continue }
			events.append(XPEvent(sourceID: id, timestamp: sample.end, source: source, value: xp, statKey: stat, workoutType: sample.workoutType))
			seen.insert(id)
		}
		return events
	}
	
	static func nightEvents(for days: [DailySignal], existing: Set<String>,
							now: Date = .now, calendar: Calendar = .current) -> [XPEvent] {
		var events: [XPEvent] = []
		for signal in days {
			guard let minutes = signal.sleepMinutes, minutes >= sleepCountedMinutes.lowerBound, isClosed(signal.day, now: now, calendar: calendar) else { continue }
			let id = "sleep-" + dayKey(signal.day, calendar: calendar)
			let xp = Int((min(minutes, sleepCountedMinutes.upperBound) / sleepMinutesPerXP).rounded())
			guard xp > 0, !existing.contains(id) else { continue }
			events.append(XPEvent(sourceID: id, timestamp: calendar.startOfDay(for: signal.day), source: .sleep, value: xp, statKey: .vit))
		}
		return events
	}
	
	static func pillarEvents(for inputs: [DayInput], existing: Set<String>,
							 calendar: Calendar = .current) -> [XPEvent] {
		var events: [XPEvent] = []
		for input in inputs where input.pillars >= 2 {
			let id = "pillars-" + dayKey(input.day, calendar: calendar)
			guard !existing.contains(id) else { continue }
			events.append(XPEvent(sourceID: id, timestamp: calendar.startOfDay(for: input.day),
								  source: .consistency, value: pillarDayXP, statKey: .will))
		}
		return events
	}
	
	/// One award per day with food logged.
	static func foodDayEvent(on date: Date, existing: Set<String>, calendar: Calendar = .current) -> XPEvent? {
		let id = "food-" + dayKey(date, calendar: calendar)
		guard !existing.contains(id) else { return nil }
		return XPEvent(sourceID: id, timestamp: calendar.startOfDay(for: date), source: .foodDay, value: foodDayXP, statKey: .will)
	}

	static func dayKey(_ date: Date, calendar: Calendar) -> String {
		let parts = calendar.dateComponents([.year, .month, .day], from: date)
		return String(format: "%04ld-%02ld-%02ld", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
	}

	private static func isClosed(_ day: Date, now: Date, calendar: Calendar) -> Bool {
		let start = calendar.startOfDay(for: day)
		guard let closes = calendar.date(bySettingHour: nightClosesAtHour, minute: 0, second: 0, of: start) else { return false }
		return now >= closes
	}
}
