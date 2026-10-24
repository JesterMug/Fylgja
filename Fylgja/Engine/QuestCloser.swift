//
//  QuestCloser.swift
//  Fylgja
//
//  Created by JesterMug on 21/10/2026.
//

import Foundation

struct QuestProgress: Equatable {
	var recorded: Double = 0	// in the condition's unit: minutes, metres, steps or foods
	var note: String? = nil
}

/// Decides whether a quest is completed, still open or missed, which sample closed it, and how far it has got
enum QuestCloser {
	struct Workout {
		let id: String
		let start: Date
		let end: Date
		let workoutType: UInt?
		var metres: Double? = nil
		
		var minutes: Double {
			end.timeIntervalSince(start) / 60
		}
	}
	
	struct Day {
		let day: Date
		let sleepMinutes: Double?
		let mindfulMinutes: Double
		var steps: Double? = nil
	}
	
	struct Meal {
		let id: String
		let date: Date
		var name: String? = nil
	}
	
	struct Evidence {
		var workouts: [Workout] = []
		var days: [Day] = []
		var meals: [Meal] = []
	}
	
	enum Outcome: Equatable {
		case open
		case completed(by: String, at: Date)
		case missed
	}
	
	struct Assessment: Equatable {
		let outcome: Outcome
		var progress = QuestProgress()
	}
	
	/// Evidence wins over the deadline, so a workout that reaches Health late still completes its quest
	static func assess(_ condition: QuestCondition, issuedFor: Date, evidence: Evidence, now: Date, calendar: Calendar = .current) -> Assessment {
		let day = calendar.startOfDay(for: issuedFor)
		guard let nextDay = calendar.date(byAdding: .day, value: 1, to: day), let deadline = deadline(for: condition.kind, issuedFor: day, calendar: calendar) else {
			return Assessment(outcome: .open)
		}
		let lapsed: Outcome = now >= deadline ? .missed : .open
		let recordedAt = min(now, deadline)
		
		switch condition.kind {
		case .workout:
			let sessions = sessionsTraining(condition, from: day, to: nextDay, in: evidence)
			return assessSessions(sessions, against: condition.target, lapsed: lapsed, measure: { $0.minutes }) { session in
				"\(WorkoutCategory.name(for: session.workoutType)), \(Int(session.minutes.rounded())) min"
			}
			
		case .distance:
			let sessions = sessionsTraining(condition, from: day, to: nextDay, in: evidence)
			return assessSessions(sessions, against: condition.target, lapsed: lapsed, measure: { $0.metres ?? 0 }) { session in
				"\(WorkoutCategory.name(for: session.workoutType)), \(kilometres(session.metres ?? 0)) km"
			}
			
		case .steps:
			let steps = evidence.days.first { calendar.isDate($0.day, inSameDayAs: day) }?.steps ?? 0
			let progress = QuestProgress(recorded: steps, note: steps > 0 ? "\(Int(steps).formatted()) steps" : nil)
			if steps >= condition.target {
				return Assessment(outcome: .completed(by: "steps-" + XPAwarder.dayKey(day, calendar: calendar), at: recordedAt), progress: progress)
			}
			return Assessment(outcome: lapsed, progress: progress)
			
		case .mealLogged:
			let meals = evidence.meals
				.filter { $0.date >= day && $0.date < nextDay }
				.sorted { $0.date < $1.date }
			let needed = max(Int(condition.target), 1)
			if meals.count >= needed {
				let closing = meals[needed - 1]
				return Assessment(outcome: .completed(by: closing.id, at: closing.date), progress: QuestProgress(recorded: Double(meals.count), note: closing.name))
			}
			return Assessment(outcome: lapsed, progress: QuestProgress(recorded: Double(meals.count), note: meals.last?.name))
			
		case .sleep:
			// tonight's sleep is filed on tomorrow's day
			let minutes = evidence.days.first { calendar.isDate($0.day, inSameDayAs: nextDay) }?.sleepMinutes ?? 0
			let progress = QuestProgress(recorded: minutes, note: minutes > 0 ? "Asleep \(SignalBuilder.duration(minutes))" : nil)
			if minutes >= condition.target {
				return Assessment(outcome: .completed(by: "sleep-" + XPAwarder.dayKey(nextDay, calendar: calendar), at: recordedAt), progress: progress)
			}
			return Assessment(outcome: lapsed, progress: progress)
			
		case .mindful:
			let minutes = evidence.days.first { calendar.isDate($0.day, inSameDayAs: day) }?.mindfulMinutes ?? 0
			let progress = QuestProgress(recorded: minutes, note: minutes > 0 ? "Mindful sessions, \(Int(minutes.rounded())) min" : nil)
			if minutes >= condition.target {
				return Assessment(outcome: .completed(by: "mindful-" + XPAwarder.dayKey(day, calendar: calendar), at: recordedAt), progress: progress)
			}
			return Assessment(outcome: lapsed, progress: progress)
		}
	}
	
	/// Midnight for day quests. A sleep quest waits until the night closes at noon
	static func deadline(for kind: QuestConditionKind, issuedFor: Date, calendar: Calendar = .current) -> Date? {
		guard let nextDay = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: issuedFor)) else { return nil }
		switch kind {
		case .sleep:
			return calendar.date(bySettingHour: XPAwarder.nightClosesAtHour, minute: 0, second: 0, of: nextDay)
		case .workout, .distance, .steps, .mindful, .mealLogged:
			return nextDay
		}
	}
	
	/// Sessions that started on the quest's day and count for it.
	private static func sessionsTraining(_ condition: QuestCondition, from day: Date, to nextDay: Date, in evidence: Evidence) -> [Workout] {
		evidence.workouts.filter { session in
			guard session.start >= day && session.start < nextDay else { return false }
			if let wanted = condition.workoutType {
				return session.workoutType == wanted
			}
			return WorkoutCategory.shares(for: session.workoutType)[condition.stat] != nil
		}
	}
	
	/// One session has to reach the target on its own. The earliest that does closes the quest, until then progress is the best one
	private static func assessSessions(_ sessions: [Workout], against target: Double, lapsed: Outcome, measure: (Workout) -> Double, note: (Workout) -> String) -> Assessment {
		if let closing = sessions.filter({ measure($0) >= target }).min(by: { $0.end < $1.end }) {
			return Assessment(outcome: .completed(by: closing.id, at: closing.end), progress: QuestProgress(recorded: measure(closing), note: note(closing)))
		}
		if let best = sessions.max(by: { measure($0) < measure($1) }), measure(best) > 0 {
			return Assessment(outcome: lapsed, progress: QuestProgress(recorded: measure(best), note: note(best)))
		}
		return Assessment(outcome: lapsed)
	}
	
	/// Metres as kilometres with at most one decimal
	static func kilometres(_ metres: Double) -> String {
		(metres / 1000).formatted(.number.precision(.fractionLength(0...1)))
	}
}
