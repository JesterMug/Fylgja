//
//  SignalBuilder.swift
//  Fylgja
//
//  Created by JesterMug on 5/10/2026.
//

import Foundation

enum SignalBuilder {
	// MARK: Qualifying days
	static let qualifyingRaw = 2.0
	static let qualifyingSteps = 7_500.0
	static let qualifyingSleepHours = 6.0

	// MARK: Effort
	static let effortRange = 0.5...1.5
	static let kcalPerMinuteAtFullEffort = 8.0
	static let heartRateReserveAtFullEffort = 0.6
	static let metsAtFullEffort = 6.0
	// Workouts with a recorded peak heart rate needed before the recorded maximum is trusted
	static let workoutsForMaxHeartRate = 10
	// Used when there are too few workouts and no date of birth
	static let defaultMaxHeartRate = 190.0
	
	// MARK: Pace
	static let paceRange = 0.85...1.2
	static let paceWindowDays = 90
	static let paceMinimumSessions = 5
	
	// MARK: Steps and VO2 max
	static let stepsFloor = 5000.0
	static let pointsPerThousandSteps = 0.15
	static let maxStepPoints = 1.5
	static let vo2MaxWindowDays = 90
	static let pointsPerVO2MaxUnit = 4.0
	
	// MARK: Sleep and recovery
	static let sleepPoints = 1.5
	/// Lower sleep hours per night than this number earn no VIT
	static let sleepMinimumHours = 5.0
	static let sleepTargetHours = 7.5
	static let sleepCap = 1.1
	static let consistencyNights = 14
	// Nights out of the last 14 before the midpoint is compared
	static let consistencyMinimumNights = 7
	static let consistencySpreadHours = 3.0
	static let maxConsistencyPenalty = 0.5
	static let recoveryRange = 0.8...1.2
	static let baselineDays = 30
	static let baselineMinimumDays = 14
	static let mindfulPoints = 0.5
	static let mindfulFullMinutes = 10.0
	
	// MARK: WILL
	static let trainingMinutes = 10.0
	static let recoveryMindfulMinutes = 5.0
	static let twoPillarPoints = 1.4
	static let threePillarPoints = 2.1
	static let streakCap = 28
	static let streakDivisor = 56.0
	
	// MARK: Build
	static func build(sessions: [SessionSignal], days: [DailySignal], foodDays: Set<Date>,
					  dateOfBirth: Date?, calendar: Calendar = .current) -> [DayInput] {
		var inputs: [Date: DayInput] = [:]
		let index = SignalIndex(days, calendar: calendar)
		var trainingDays: Set<Date> = []

		// Workouts that go to STR and AGI
		let ordered = sessions.filter { $0.minutes > 0 }.sorted { $0.start < $1.start }
		for (position, session) in ordered.enumerated() {
			let day = calendar.startOfDay(for: session.end)
			let earlier = ordered[..<position]
			let resting = index.signal(on: day)?.restingHeartRate
				?? median(index.values(before: day, days: baselineDays) { $0.restingHeartRate })
			let sessionEffort = effort(for: session, earlier: earlier, restingHeartRate: resting,
									   dateOfBirth: dateOfBirth, calendar: calendar)
			let base = session.minutes / 10 * sessionEffort

			for (key, share) in WorkoutCategory.shares(for: session.workoutType) {
				var raw = base * share
				var detail = ["effort \(format(sessionEffort))"]
				if key == .agi {
					let sessionPace = pace(for: session, earlier: earlier, calendar: calendar)
					raw *= sessionPace
					detail.append("pace \(format(sessionPace))")
				}
				if share < 1 { detail.append("half to each") }
				let note = StimulusNote(
					title: "\(WorkoutCategory.name(for: session.workoutType)) · \(Int(session.minutes.rounded())) min",
					detail: detail.joined(separator: " · "),
					raw: raw)

				inputs[day, default: DayInput(day: day)].raw[key, default: 0] += raw
				inputs[day, default: DayInput(day: day)].notes[key, default: []].append(note)
				if raw >= qualifyingRaw {
					inputs[day, default: DayInput(day: day)].qualifies.insert(key)
				}
			}
			if session.minutes >= trainingMinutes { trainingDays.insert(day) }
		}

		// Daily signals to AGI (steps, VO2 max) and VIT (sleep, mindful minutes)
		for signal in days {
			let day = calendar.startOfDay(for: signal.day)
			var input = inputs[day] ?? DayInput(day: day)

			if let steps = signal.steps, steps > 0 {
				let raw = min(max(0, steps - stepsFloor) / 1_000 * pointsPerThousandSteps, maxStepPoints)
				if raw > 0 {
					input.raw[.agi, default: 0] += raw
					input.notes[.agi, default: []].append(StimulusNote(title: "Steps · \(Int(steps).formatted())", raw: raw))
				}
				if steps >= qualifyingSteps { input.qualifies.insert(.agi) }
			}
			
			if let vo2Max = signal.vo2Max,
			   let best = index.values(before: day, days: vo2MaxWindowDays, { $0.vo2Max }).max(),
			   vo2Max > best {
				let raw = pointsPerVO2MaxUnit * (vo2Max - best)
				input.raw[.agi, default: 0] += raw
				input.notes[.agi, default: []].append(StimulusNote(
					title: "VO₂ max · \(format(vo2Max, digits: 1))",
					detail: "above your 90-day best of \(format(best, digits: 1))",
					raw: raw))
			}
			
			if let minutes = signal.sleepMinutes, minutes > 0 {
				let hours = minutes / 60
				let nightConsistency = consistency(for: signal, day: day, index: index, calendar: calendar)
				let nightRecovery = recovery(for: signal, day: day, index: index)
				let credit = min(max(0, (hours - sleepMinimumHours) / (sleepTargetHours - sleepMinimumHours)), sleepCap)
				let raw = sleepPoints * credit * nightConsistency * nightRecovery
				// A short night still counts as sleep data, so VIT stays available, and the ledger shows it with no gain
				input.hadSleepData = true
				if hours >= qualifyingSleepHours { input.qualifies.insert(.vit) }
				if raw > 0 {
					input.raw[.vit, default: 0] += raw
				}
				let detail = raw > 0 ? "consistency \(format(nightConsistency)) · recovery \(format(nightRecovery))" : "Below \(Int(sleepMinimumHours)) hours minimum."
				input.notes[.vit, default: []].append(StimulusNote(title: "Sleep · \(duration(minutes))", detail: detail, raw: raw))
			}
			
			if signal.mindfulMinutes > 0 {
				let raw = mindfulPoints * min(signal.mindfulMinutes / mindfulFullMinutes, 1)
				input.raw[.vit, default: 0] += raw
				input.notes[.vit, default: []].append(StimulusNote(title: "Mindful · \(Int(signal.mindfulMinutes.rounded())) min", raw: raw))
			}

			inputs[day] = input
		}

		// WILL: pillar days in date order
		let food = Set(foodDays.map { calendar.startOfDay(for: $0) })
		var streak = 0
		var previousPillarDay: Date?
		for day in Set(inputs.keys).union(food).sorted() {
			let signal = index.signal(on: day)
			let slept = (signal?.sleepMinutes ?? 0) >= qualifyingSleepHours * 60
			let mindful = (signal?.mindfulMinutes ?? 0) >= recoveryMindfulMinutes
			let pillars = [trainingDays.contains(day), slept || mindful, food.contains(day)].filter { $0 }.count
			inputs[day, default: DayInput(day: day)].pillars = pillars
			guard pillars >= 2 else { continue }

			let yesterday = calendar.date(byAdding: .day, value: -1, to: day)
			streak = previousPillarDay == yesterday ? streak + 1 : 1
			previousPillarDay = day

			let points = pillars == 3 ? threePillarPoints : twoPillarPoints
			let raw = points * (1 + Double(min(streak, streakCap)) / streakDivisor)
			inputs[day]?.raw[.will] = raw
			inputs[day]?.qualifies.insert(.will)
			inputs[day]?.notes[.will] = [StimulusNote(title: "\(pillars) pillars", detail: "day \(streak) of a streak", raw: raw)]
		}
		return inputs.values.sorted { $0.day < $1.day }
	}
	
	// MARK: Parts
	static func effort(for session: SessionSignal, earlier: ArraySlice<SessionSignal>, restingHeartRate: Double?,
					   dateOfBirth: Date?, calendar: Calendar) -> Double {
		var parts: [Double] = []
		if session.energy > 0 {
			parts.append(session.energy / session.minutes / kcalPerMinuteAtFullEffort)
		}
		if let average = session.averageHeartRate, let resting = restingHeartRate {
			let maximum = maxHeartRate(before: session.start, earlier: earlier, dateOfBirth: dateOfBirth, calendar: calendar)
			if maximum > resting {
				parts.append((average - resting) / (maximum - resting) / heartRateReserveAtFullEffort)
			}
		}
		if let mets = session.mets, mets > 0 {
			parts.append(mets / metsAtFullEffort)
		}
		guard !parts.isEmpty else { return 1 }
		return clamp(parts.reduce(0, +) / Double(parts.count), to: effortRange)
	}
	
	/// The highest heart rate in a workout over the past 12 months until there are enough workouts. 208 − 0.7 × age from the date of birth, or 190 without one
	static func maxHeartRate(before date: Date, earlier: ArraySlice<SessionSignal>,
							 dateOfBirth: Date?, calendar: Calendar) -> Double {
		let yearAgo = calendar.date(byAdding: .year, value: -1, to: date) ?? date
		let recorded = earlier.filter { $0.start >= yearAgo }.compactMap(\.maxHeartRate)
		if recorded.count >= workoutsForMaxHeartRate, let highest = recorded.max() {
			return highest
		}
		if let dateOfBirth, let age = calendar.dateComponents([.year], from: dateOfBirth, to: date).year {
			return 208 - 0.7 * Double(age)
		}
		return defaultMaxHeartRate
	}
	
	/// This session's speed against the 90-day median for the same activity, 1.0 without distance or without 5 earlier sessions to compare with
	static func pace(for session: SessionSignal, earlier: ArraySlice<SessionSignal>, calendar: Calendar) -> Double {
		guard let speed = session.speed else { return 1 }
		let windowStart = calendar.date(byAdding: .day, value: -paceWindowDays, to: session.start) ?? session.start
		let speeds = earlier
			.filter { $0.workoutType == session.workoutType && $0.start >= windowStart }
			.compactMap(\.speed)
		guard speeds.count >= paceMinimumSessions, let typical = median(speeds), typical > 0 else { return 1 }
		return clamp(speed / typical, to: paceRange)
	}
	
	/// the distance of tonight's sleep midpoint from the 14-night median, as a share of 3 hours
	static func consistency(for signal: DailySignal, day: Date, index: SignalIndex, calendar: Calendar) -> Double {
		guard let midpoint = signal.sleepMidpoint else { return 1 }
		let recent = index.values(before: day, days: consistencyNights) { other in
			other.sleepMidpoint.map { $0.timeIntervalSince(calendar.startOfDay(for: other.day)) / 60 }
		}
		guard recent.count >= consistencyMinimumNights, let typical = median(recent) else { return 1 }
		let tonight = midpoint.timeIntervalSince(day) / 60
		return 1 - min(abs(tonight - typical) / (consistencySpreadHours * 60), maxConsistencyPenalty)
	}
	
	/// That day's HRV against the 30-day median, and the 30-day median resting heart rate against that days
	static func recovery(for signal: DailySignal, day: Date, index: SignalIndex) -> Double {
		var parts: [Double] = []
		if let hrv = signal.hrv, let normal = baseline(before: day, index: index, { $0.hrv }), normal > 0 {
			parts.append(hrv / normal)
		}
		if let resting = signal.restingHeartRate, resting > 0,
		   let normal = baseline(before: day, index: index, { $0.restingHeartRate }) {
			parts.append(normal / resting)
		}
		guard !parts.isEmpty else { return 1 }
		return clamp(parts.reduce(0, +) / Double(parts.count), to: recoveryRange)
	}

	private static func baseline(before day: Date, index: SignalIndex, _ value: (DailySignal) -> Double?) -> Double? {
		let values = index.values(before: day, days: baselineDays, value)
		guard values.count >= baselineMinimumDays else { return nil }
		return median(values)
	}
	
	// MARK: Helpers

	static func median(_ values: [Double]) -> Double? {
		guard !values.isEmpty else { return nil }
		let sorted = values.sorted()
		let middle = sorted.count / 2
		return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
	}

	private static func clamp(_ value: Double, to range: ClosedRange<Double>) -> Double {
		min(max(value, range.lowerBound), range.upperBound)
	}

	private static func format(_ value: Double, digits: Int = 2) -> String {
		value.formatted(.number.precision(.fractionLength(digits)))
	}
		
	private static func duration(_ minutes: Double) -> String {
		let total = Int(minutes.rounded())
		return "\(total / 60) h \(total % 60) min"
	}
}

struct SignalIndex {
	private let calendar: Calendar
	private let origin: Date
	private let byNumber: [Int: DailySignal]

	init(_ days: [DailySignal], calendar: Calendar) {
		self.calendar = calendar
		let origin = calendar.startOfDay(for: days.map(\.day).min() ?? .now)
		self.origin = origin
		var byNumber: [Int: DailySignal] = [:]
		for signal in days {
			let number = calendar.dateComponents([.day], from: origin, to: calendar.startOfDay(for: signal.day)).day ?? 0
			byNumber[number] = signal
		}
		self.byNumber = byNumber
	}

	func signal(on day: Date) -> DailySignal? {
		byNumber[number(of: day)]
	}
	
	func values(before day: Date, days: Int, _ value: (DailySignal) -> Double?) -> [Double] {
		let today = number(of: day)
		return (1...max(days, 1)).compactMap { byNumber[today - $0].flatMap(value) }
	}

	private func number(of day: Date) -> Int {
		calendar.dateComponents([.day], from: origin, to: calendar.startOfDay(for: day)).day ?? 0
	}
}
