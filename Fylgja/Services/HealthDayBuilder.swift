//
//  HealthDayBuilder.swift
//  Fylgja
//
//  Created by JesterMug on 5/10/2026.
//

import Foundation

enum HealthDayBuilder {
	static let eveningOffset: TimeInterval = 6 * 3_600
	
	static func days(asleep: [DateInterval],
					 mindful: [DateInterval] = [],
					 hrv: [Date: Double] = [:],
					 restingHeartRate: [Date: Double] = [:],
					 steps: [Date: Double] = [:],
					 vo2Max: [Date: Double] = [:],
					 calendar: Calendar = .current) -> [HealthDay] {
		var days: [Date: HealthDay] = [:]
		
		var nights: [Date: [DateInterval]] = [:]
		for block in merged(asleep) {
			nights[nightDay(for: block, calendar: calendar), default: []].append(block)
		}
		for (day, blocks) in nights {
			let longest = blocks.max { $0.duration < $1.duration }
			days[day, default: HealthDay(day: day)].sleepMinutes = blocks.reduce(0) { $0 + $1.duration } / 60
			days[day, default: HealthDay(day: day)].sleepMidpoint = longest.map { $0.start.addingTimeInterval($0.duration / 2) }
		}
		
		var sessions: [Date: [DateInterval]] = [:]
		for interval in mindful where interval.duration > 0 {
			sessions[calendar.startOfDay(for: interval.start), default: []].append(interval)
		}
		for (day, intervals) in sessions {
			days[day, default: HealthDay(day: day)].mindfulMinutes = merged(intervals).reduce(0) { $0 + $1.duration } / 60
		}
		
		for (date, value) in hrv {
			let day = calendar.startOfDay(for: date)
			days[day, default: HealthDay(day: day)].hrv = value
		}
		for (date, value) in restingHeartRate {
			let day = calendar.startOfDay(for: date)
			days[day, default: HealthDay(day: day)].restingHeartRate = value
		}
		for (date, value) in steps {
			let day = calendar.startOfDay(for: date)
			days[day, default: HealthDay(day: day)].steps = value
		}
		for (date, value) in vo2Max {
			let day = calendar.startOfDay(for: date)
			days[day, default: HealthDay(day: day)].vo2Max = value
		}
		
		return days.values.sorted { $0.day < $1.day }
	}
	
	/// The morning a block of sleep belongs to
	static func nightDay(for block: DateInterval, calendar: Calendar) -> Date {
		calendar.startOfDay(for: block.end.addingTimeInterval(eveningOffset))
	}

	/// Overlapping intervals joined into one
	static func merged(_ intervals: [DateInterval]) -> [DateInterval] {
		var result: [DateInterval] = []
		for interval in intervals.sorted(by: { $0.start < $1.start }) where interval.duration > 0 {
			if let last = result.last, interval.start <= last.end {
				result[result.count - 1] = DateInterval(start: last.start, end: max(last.end, interval.end))
			} else {
				result.append(interval)
			}
		}
		return result
	}
}
