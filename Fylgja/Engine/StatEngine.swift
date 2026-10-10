//
//  StatEngine.swift
//  Fylgja
//
//  Created by JesterMug on 5/10/2026.
//

import Foundation

/// The constants for one statistic
struct StatParams {
	let retention: Double
	let halfLifeDays: Double
	let softCap: Double
	let graceDays: Int
}

/// One input behind a day's stimulus, kept so the ledger can show where a number came from
struct StimulusNote {
	let title: String
	var detail: String = ""
	var source: String? = nil
	let raw: Double
}

/// One calendar day of stimulus built by SignalBuilder
struct DayInput {
	let day: Date
	var raw: [StatKey: Double] = [:]		// stimulus for each stat that day
	var qualifies: Set<StatKey> = []		// stats whose grace period this day resets
	var hadSleepData = false
	var pillars = 0
	var notes: [StatKey: [StimulusNote]] = [:]
}

/// One stat on one day of the replay
struct StatDay {
	let day: Date
	let value: Double
	let peak: Double
	let gain: Double
	let decaying: Bool
	var valueBefore: Double = 0
	var raw: Double = 0
	var retraining = false
	var decayed: Double = 0		// what decay took that day
	var floor: Double = 0
	var daysSinceQualifying: Int? = nil
	var notes: [StimulusNote] = []
}

/// One stat after the replay.
struct StatResult {
	let value: Double
	let peak: Double
	let floor: Double
	let lastQualifying: Date?
	let history: [StatDay]
}

enum StatEngine {
	static let s0 = 100.0
	static let retrainingThreshold = 0.9
	static let retrainingBonus = 1.5
	
	static func params(for key: StatKey) -> StatParams {
		switch key {
		case .str:  StatParams(retention: 0.70, halfLifeDays: 35, softCap: 10, graceDays: 7)
		case .agi:  StatParams(retention: 0.65, halfLifeDays: 21, softCap: 10, graceDays: 7)
		case .vit:  StatParams(retention: 0.55, halfLifeDays: 10, softCap: 6,  graceDays: 4)
		case .will: StatParams(retention: 0.30, halfLifeDays: 7,  softCap: 6,  graceDays: 2)
		}
	}
	/// So that one huge session can't do a work of one month of many sessions
	static func softCap(_ raw: Double, cap: Double) -> Double {
		guard raw > 0, cap > 0 else { return 0 }
		return cap * (1 - exp(-raw / cap))
	}
	
	static func step(value: Double, peak: Double, raw: Double,
					 daysSinceQualifying: Int?, params: StatParams)
	-> (value: Double, gain: Double, decaying: Bool) {
		var gain = softCap(raw, cap: params.softCap) * s0 / (s0 + value)
		if value < retrainingThreshold * peak {
			gain *= retrainingBonus
		}
		var newValue = value + gain

		let pastGrace = daysSinceQualifying.map { $0 > params.graceDays } ?? true
		guard pastGrace else { return (newValue, gain, false) }

		let floor = peak * params.retention
		if newValue > floor {
			newValue = floor + (newValue - floor) * pow(0.5, 1 / params.halfLifeDays)
		}
		return (newValue, gain, true)
	}
	
	/// Every stat over every day, from the first input to today. Empty days still step for the decay, and inputs after today are ignored
	static func replay(_ inputs: [DayInput], through today: Date, calendar: Calendar = .current) -> [StatKey: StatResult] {
		let lastDay = calendar.startOfDay(for: today)

		// One input per day, and two inputs for the same day are merged
		var byDay: [Date: DayInput] = [:]
		for input in inputs {
			let day = calendar.startOfDay(for: input.day)
			guard day <= lastDay else { continue }
			var merged = byDay[day] ?? DayInput(day: day)
			for (key, raw) in input.raw { merged.raw[key, default: 0] += raw }
			merged.qualifies.formUnion(input.qualifies)
			merged.hadSleepData = merged.hadSleepData || input.hadSleepData
			merged.pillars = max(merged.pillars, input.pillars)
			for (key, notes) in input.notes { merged.notes[key, default: []] += notes }
			byDay[day] = merged
		}
		guard let firstDay = byDay.keys.min() else { return [:] }

		var value: [StatKey: Double] = [:]
		var peak: [StatKey: Double] = [:]
		var lastQualifying: [StatKey: Date] = [:]
		var history: [StatKey: [StatDay]] = [:]

		var day = firstDay
		while day <= lastDay {
			let input = byDay[day]
			for key in StatKey.allCases {
				let p = params(for: key)
				if input?.qualifies.contains(key) == true {
					lastQualifying[key] = day
				}
				let since = lastQualifying[key].flatMap {
					calendar.dateComponents([.day], from: $0, to: day).day
				}
				let before = value[key] ?? 0
				let oldPeak = peak[key] ?? 0
				let raw = input?.raw[key] ?? 0
				let result = step(value: before, peak: oldPeak, raw: raw, daysSinceQualifying: since, params: p)
				value[key] = result.value
				peak[key] = max(oldPeak, result.value)
				history[key, default: []].append(StatDay(
					day: day, value: result.value, peak: peak[key] ?? 0, gain: result.gain, decaying: result.decaying,
					valueBefore: before, raw: raw,
					retraining: raw > 0 && before < retrainingThreshold * oldPeak,
					decayed: max(0, before + result.gain - result.value),
					floor: oldPeak * p.retention,
					daysSinceQualifying: since,
					notes: input?.notes[key] ?? []))
			}
			guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
			day = next
		}

		var results: [StatKey: StatResult] = [:]
		for key in StatKey.allCases {
			let p = params(for: key)
			let best = peak[key] ?? 0
			results[key] = StatResult(value: value[key] ?? 0, peak: best, floor: best * p.retention, lastQualifying: lastQualifying[key], history: history[key] ?? [])
		}
		return results
	}

	/// VIT exists once any day had sleep data, without it the user is unranked
	static func vitAvailable(_ inputs: [DayInput]) -> Bool {
		inputs.contains { $0.hadSleepData }
	}
}

extension StatResult {
	/// Today's value minus the value days ago
	func change(overDays days: Int) -> Double {
		guard let today = history.last else { return 0 }
		let index = history.count - 1 - days
		return today.value - (index >= 0 ? history[index].value : 0)
	}
	
	var isDecaying: Bool {
		history.last?.decaying ?? false
	}
}
