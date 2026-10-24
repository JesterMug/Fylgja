//
//  QuestStore.swift
//  Fylgja
//
//  Created by JesterMug on 22/10/2026.
//

import Foundation
import SwiftData

/// Issues each day's quests and closes them as Health and the food log fill in.
final class QuestStore {
	/// Health from a Watch can reach the phone hours or days late, so recent quests are checked again
	static let lateArrivalDays = 3
	
	private let context: ModelContext
	
	init(context: ModelContext) {
		self.context = context
	}
	
	/// Issues today's quests if there are none yet, then completes or misses open ones. Returns the progress of recent quests.
	func update(for standing: QuestGenerator.Standing, now: Date = .now, calendar: Calendar = .current) throws -> [UUID: QuestProgress] {
		try issueIfNeeded(for: standing, now: now, calendar: calendar)
		
		let assessed = try assessments(now: now, calendar: calendar)
		for (quest, assessment) in assessed {
			switch assessment.outcome {
			case .completed(let sourceID, let date):
				_ = quest.complete(by: sourceID, at: date)
			case .missed:
				_ = quest.markMissed()
			case .open:
				break
			}
		}
		return progress(from: assessed)
	}
	
	/// The progress of recent quests without changing any of them
	func progress(now: Date = .now, calendar: Calendar = .current) throws -> [UUID: QuestProgress] {
		progress(from: try assessments(now: now, calendar: calendar))
	}
	
	private func issueIfNeeded(for standing: QuestGenerator.Standing, now: Date, calendar: Calendar) throws {
		guard try context.fetchCount(FetchDescriptor<PlayerProfile>()) > 0 else { return }
		let today = calendar.startOfDay(for: now)
		guard let weekAgo = calendar.date(byAdding: .day, value: -QuestGenerator.varietyDays, to: today), let routineStart = calendar.date(byAdding: .day, value: -QuestGenerator.habitDays, to: today) else { return }
		
		let recent = try context.fetch(FetchDescriptor<Quest>(predicate: #Predicate { $0.issuedFor >= weekAgo }))
		guard !recent.contains(where: { calendar.isDate($0.issuedFor, inSameDayAs: today) }) else { return }
		
		// each objective with the last day it was issued
		var lastIssued: [String: Date] = [:]
		for quest in recent {
			lastIssued[quest.objective] = max(lastIssued[quest.objective] ?? .distantPast, quest.issuedFor)
		}
		
		let habits = QuestGenerator.habits(from: try evidence(since: routineStart), now: now, calendar: calendar)
		let picks = QuestGenerator.quests(for: standing, habits: habits, recent: lastIssued)
		for (order, pick) in picks.enumerated() {
			context.insert(Quest(pick, order: order, issuedFor: today))
		}
	}
	
	/// Every quest that is still open or was issued in the last few days checked against the evidence
	private func assessments(now: Date, calendar: Calendar) throws -> [(Quest, QuestCloser.Assessment)] {
		let issued = QuestState.issued.rawValue
		guard let since = calendar.date(byAdding: .day, value: -Self.lateArrivalDays, to: calendar.startOfDay(for: now)) else { return [] }
		let quests = try context.fetch(FetchDescriptor<Quest>(predicate: #Predicate { $0.issuedFor >= since || $0.stateRaw == issued }))
		guard let earliest = quests.map(\.issuedFor).min() else { return [] }
		
		let evidence = try evidence(since: calendar.startOfDay(for: earliest))
		return quests.map { quest in
			(quest, QuestCloser.assess(quest.condition, issuedFor: quest.issuedFor, evidence: evidence, now: now, calendar: calendar))
		}
	}
	
	private func progress(from assessed: [(Quest, QuestCloser.Assessment)]) -> [UUID: QuestProgress] {
		Dictionary(assessed.map { ($0.0.id, $0.1.progress) }, uniquingKeysWith: { first, _ in first })
	}
	
	private func evidence(since start: Date) throws -> QuestCloser.Evidence {
		let sessions = try context.fetch(FetchDescriptor<SessionSignal>(predicate: #Predicate { $0.start >= start }))
		let days = try context.fetch(FetchDescriptor<DailySignal>(predicate: #Predicate { $0.day >= start }))
		let entries = try context.fetch(FetchDescriptor<FoodEntry>(predicate: #Predicate { $0.date >= start }))
		
		return QuestCloser.Evidence(
			workouts: sessions.map { QuestCloser.Workout(id: $0.workoutID, start: $0.start, end: $0.end, workoutType: $0.workoutType, metres: $0.distance) },
			days: days.map { QuestCloser.Day(day: $0.day, sleepMinutes: $0.sleepMinutes, mindfulMinutes: $0.mindfulMinutes, steps: $0.steps) },
			meals: entries.map { QuestCloser.Meal(id: $0.id.uuidString, date: $0.date, name: $0.item?.name) })
	}
}
