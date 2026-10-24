//
//  QuestGenerator.swift
//  Fylgja
//
//  Created by JesterMug on 21/10/2026.
//

import HealthKit

/// Picks the day's quests: one per pillar (training, recovery, food), aimed at the user's weakest point and drawn from what they actually do
enum QuestGenerator {
	struct Standing {
		var rank: Rank?
		var values: [StatKey: Double]
		var peaks: [StatKey: Double] = [:]
		var vitAvailable: Bool
	}
	
	/// The activity a user does most for a stat, and how long or far they usually go
	struct Activity: Equatable {
		let workoutType: UInt
		let minutes: Double
		var metres: Double? = nil
	}
	
	/// What the player has done in the four weeks before today, so quests fit them
	struct Habits: Equatable {
		var usualSession: [StatKey: Double] = [:]	// median minutes of STR and AGI sessions
		var favourite: [StatKey: Activity] = [:]
		var usualSteps: Double? = nil
		var usualMindful: Double? = nil				// median minutes on days with mindful sessions
		var lastNightSleep: Double? = nil
	}
	
	/// A quest to issue and why it was chosen
	struct Pick: Equatable {
		let template: QuestTemplate
		let reason: String
	}
	
	struct Focus: Equatable {
		let stat: StatKey
		let reason: String
	}
	
	/// A quest that suits the user, with a sentence about its size when it comes from their routine
	private struct Candidate {
		let template: QuestTemplate
		var sizing: String? = nil
	}
	
	/// After a night shorter than this, the day is a recovery day
	static let recoveryDaySleepHours = SignalBuilder.qualifyingSleepHours
	/// How far back the routine is read
	static let habitDays = 28
	/// How far back quests are remembered, so each one takes its turn
	static let varietyDays = 7
	/// An activity done at least this often in the routine counts as a favourite
	static let favouriteSessions = 2
	
	static let sessionMinutes = 20.0...60.0
	static let mindfulMinutes = 5.0...30.0
	static let stepCounts = 4_000.0...15_000.0
	static let kilometres = 1.0...42.0
	static let defaultSessionMinutes = 30
	static let defaultMindfulMinutes = 10
	static let defaultSteps = Int(SignalBuilder.qualifyingSteps)
	
	/// recent maps each objective issued in the last week to the day it was last issued
	static func quests(for standing: Standing, habits: Habits = Habits(), recent: [String: Date] = [:]) -> [Pick] {
		if let slept = habits.lastNightSleep, slept < recoveryDaySleepHours * 60 {
			return recoveryDay(slept: slept, habits: habits, recent: recent)
		}
		
		let focus = focus(for: standing)
		let value: (StatKey) -> Double = { standing.values[$0] ?? 0 }
		let training = focus.stat == .str || focus.stat == .agi ? focus.stat : lowest([.str, .agi], by: value)
		let stats = [training, .vit, .will]
		let ordered = [focus.stat] + stats.filter { $0 != focus.stat }
		
		return ordered.enumerated().compactMap { index, stat in
			guard let choice = leastRecent(candidates(for: stat, standing: standing, habits: habits), recent: recent) else { return nil }
			let why = index == 0 ? focus.reason : QuestLibrary.pillarReason(for: choice.template.condition)
			return Pick(template: choice.template, reason: [why, choice.sizing].compactMap { $0 }.joined(separator: " "))
		}
	}
	
	/// The stat the day's quests lean toward, and the sentence that says why
	static func focus(for standing: Standing) -> Focus {
		let value: (StatKey) -> Double = { standing.values[$0] ?? 0 }
		
		if StatKey.allCases.allSatisfy({ value($0) == 0 }) {
			return Focus(stat: .str, reason: "Nothing is recorded yet, so today has one quest for each pillar.")
		}
		
		guard standing.rank != nil else {
			let trained = StatKey.allCases.filter { $0 != .vit }
			let room: (StatKey) -> Double = { key in
				let peak = standing.peaks[key] ?? 0
				return value(key) < peak * StatEngine.retrainingThreshold ? peak - value(key) : 0
			}
			if let key = mostBehind(trained, by: room) {
				return Focus(stat: key, reason: "\(key.title) is \(points(room(key))) below its peak, so training earns it back \(StatEngine.retrainingBonus.formatted()) times faster.")
			}
			return lowestFocus(trained, by: value)
		}
		
		if let gate = RankEvaluator.nextGate(after: standing.rank) {
			// the stats the rank page names as short, the one furthest behind first
			for (target, count) in [(gate.minimum, gate.count), (gate.highValue, gate.highCount)] where count > 0 {
				let short = RankEvaluator.statsBelow(target, needed: count, stats: standing.values)
				if let key = mostBehind(short, by: { target - value($0) }) {
					return Focus(stat: key, reason: "\(key.title) is \(points(target - value(key))) short of the \(Int(target)) Rank \(gate.rank.rawValue) asks for.")
				}
			}
		}
		return lowestFocus(StatKey.allCases, by: value)
	}
	
	/// The user's routine over the four weeks before today, and last night's sleep
	static func habits(from evidence: QuestCloser.Evidence, now: Date, calendar: Calendar = .current) -> Habits {
		let today = calendar.startOfDay(for: now)
		let start = calendar.date(byAdding: .day, value: -habitDays, to: today) ?? today
		let sessions = evidence.workouts.filter { $0.start >= start && $0.start < today }
		let days = evidence.days.filter { $0.day >= start && $0.day < today }
		
		var habits = Habits()
		for stat in [StatKey.str, .agi] {
			habits.usualSession[stat] = median(sessions.filter { WorkoutCategory.shares(for: $0.workoutType)[stat] != nil }.map { $0.minutes })
			habits.favourite[stat] = favourite(among: sessions.filter { WorkoutCategory.stat(for: $0.workoutType) == stat })
		}
		habits.usualSteps = median(days.compactMap { $0.steps }.filter { $0 > 0 })
		habits.usualMindful = median(days.map { $0.mindfulMinutes }.filter { $0 > 0 })
		habits.lastNightSleep = evidence.days.first { calendar.isDate($0.day, inSameDayAs: today) }?.sleepMinutes
		return habits
	}
	
	// MARK: Candidates
	
	/// Every quest that suits the user for a stat, in the order they're first offered
	private static func candidates(for stat: StatKey, standing: Standing, habits: Habits) -> [Candidate] {
		switch stat {
		case .str, .agi:
			let usual = habits.usualSession[stat]
			let minutes = fit(usual, within: sessionMinutes, step: 5).map { Int($0) } ?? defaultSessionMinutes
			var list = [Candidate(template: QuestLibrary.training(stat, minutes: minutes), sizing: usual == nil ? nil : usualNote)]
			if stat == .agi {
				let steps = fit(habits.usualSteps, within: stepCounts, step: 500).map { Int($0) } ?? defaultSteps
				list.append(Candidate(template: QuestLibrary.steps(steps), sizing: habits.usualSteps == nil ? nil : usualNote))
			}
			if let favourite = habits.favourite[stat] {
				list += candidates(for: favourite)
			}
			list.append(Candidate(template: QuestLibrary.training(stat, minutes: minutes + 10), sizing: usual == nil ? nil : moreNote(10)))
			return list
		case .vit:
			// only sleep data can close a sleep quest
			return (standing.vitAvailable ? [Candidate(template: QuestLibrary.sleep)] : []) + mindfulCandidates(habits)
		case .will:
			return foodCandidates
		}
	}
	
	/// The user's favourite activity by time and, where Health records one, by distance
	private static func candidates(for favourite: Activity) -> [Candidate] {
		// ordinary strength training is already the general strength quest
		guard favourite.workoutType != HKWorkoutActivityType.traditionalStrengthTraining.rawValue else { return [] }
		let minutes = fit(favourite.minutes, within: sessionMinutes, step: 5).map { Int($0) } ?? defaultSessionMinutes
		var list = [Candidate(template: QuestLibrary.activity(favourite.workoutType, minutes: minutes), sizing: usualNote)]
		if QuestLibrary.distanceTypes.contains(favourite.workoutType),
		   let kilometres = fit(favourite.metres.map { $0 / 1000 }, within: kilometres, step: 0.5) {
			list.append(Candidate(template: QuestLibrary.distance(favourite.workoutType, metres: kilometres * 1000), sizing: usualNote))
		}
		return list
	}
	
	private static let foodCandidates = [Candidate(template: QuestLibrary.oneFood), Candidate(template: QuestLibrary.threeFoods)]
	
	private static func mindfulCandidates(_ habits: Habits) -> [Candidate] {
		let usual = habits.usualMindful
		let minutes = fit(usual, within: mindfulMinutes, step: 5).map { Int($0) } ?? defaultMindfulMinutes
		return [Candidate(template: QuestLibrary.mindful(minutes: minutes), sizing: usual == nil ? nil : usualNote),
				Candidate(template: QuestLibrary.mindful(minutes: minutes + 5), sizing: usual == nil ? nil : moreNote(5))]
	}
	
	/// After a short night, recovery first, training kept light, food as usual
	private static func recoveryDay(slept: Double, habits: Habits, recent: [String: Date]) -> [Pick] {
		var picks: [Pick] = []
		if let rest = leastRecent(mindfulCandidates(habits), recent: recent) {
			picks.append(Pick(template: rest.template, reason: "You slept \(SignalBuilder.duration(slept)). Today is a recovery day."))
		}
		picks.append(Pick(template: QuestLibrary.easyWalk, reason: "An easy walk keeps you moving without asking much after a short night."))
		if let food = leastRecent(foodCandidates, recent: recent) {
			picks.append(Pick(template: food.template, reason: QuestLibrary.pillarReason(for: food.template.condition)))
		}
		return picks
	}
	
	/// The candidate issued longest ago. One that hasn't been issued this week comes first in offer order
	private static func leastRecent(_ candidates: [Candidate], recent: [String: Date]) -> Candidate? {
		candidates.min { (recent[$0.template.objective] ?? .distantPast) < (recent[$1.template.objective] ?? .distantPast) }
	}
	
	// MARK: Helpers
	
	private static let usualNote = "That's about what you usually do."
	
	private static func moreNote(_ minutes: Int) -> String {
		"That's \(minutes) minutes more than you usually do."
	}
	
	/// A usual amount rounded to a tidy step and kept within bounds. nil when there's no routine to go on
	private static func fit(_ usual: Double?, within bounds: ClosedRange<Double>, step: Double) -> Double? {
		usual.map { min(max(($0 / step).rounded() * step, bounds.lowerBound), bounds.upperBound) }
	}
	
	/// The activity done most often, once it's been done often enough to count
	private static func favourite(among sessions: [QuestCloser.Workout]) -> Activity? {
		var byType: [UInt: [QuestCloser.Workout]] = [:]
		for session in sessions {
			guard let type = session.workoutType else { continue }
			byType[type, default: []].append(session)
		}
		// most sessions first, then the lower type number so ties always pick the same one
		guard let best = byType.max(by: { $0.value.count < $1.value.count || ($0.value.count == $1.value.count && $0.key > $1.key) }),
			  best.value.count >= favouriteSessions,
			  let minutes = median(best.value.map { $0.minutes }) else { return nil }
		return Activity(workoutType: best.key, minutes: minutes, metres: median(best.value.compactMap { $0.metres }.filter { $0 > 0 }))
	}
	
	private static func lowestFocus(_ keys: [StatKey], by value: (StatKey) -> Double) -> Focus {
		let key = lowest(keys, by: value)
		return Focus(stat: key, reason: "\(key.title) is your lowest statistic, so today starts there.")
	}
	
	/// The stat with the largest gap, the first in StatKey order on a tie. nil when nothing is behind
	private static func mostBehind(_ keys: [StatKey], by gap: (StatKey) -> Double) -> StatKey? {
		var best: StatKey?
		var bestGap = 0.0
		for key in keys where gap(key) > bestGap {
			best = key
			bestGap = gap(key)
		}
		return best
	}
	
	private static func lowest(_ keys: [StatKey], by value: (StatKey) -> Double) -> StatKey {
		keys.min { value($0) < value($1) } ?? .str
	}
	
	/// A gap in whole points
	private static func points(_ gap: Double) -> Int {
		max(Int(gap.rounded(.up)), 1)
	}
	
	private static func median(_ values: [Double]) -> Double? {
		guard !values.isEmpty else { return nil }
		let sorted = values.sorted()
		let middle = sorted.count / 2
		return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
	}

}
