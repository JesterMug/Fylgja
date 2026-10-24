//
//  ProgressionStore.swift
//  Fylgja
//
//  Created by JesterMug on 30/9/2026.
//

import Foundation
import SwiftData
import Observation

enum HealthAccess {
	case ready
	case needsRequest
	case unavailable
}

@Observable
final class ProgressionStore {
	static let rereadDays = 3
	
	let health: any HealthDataProviding
	private let context: ModelContext
	private let quests: QuestStore
	
	private(set) var totalXP: Int = 0
	private(set) var isSyncing: Bool = false
	private(set) var lastSyncError: String?
	private(set) var healthAccess: HealthAccess = .ready
	private(set) var stats: [StatKey: Double] = [:]
	private(set) var statResults: [StatKey: StatResult] = [:]
	private(set) var vitAvailable = false
	private(set) var questProgress: [UUID: QuestProgress] = [:]
	
	var level: Int {
		LevelCurve.level(forTotal: totalXP)
	}
	
	var hasNoData: Bool {
		totalXP == 0 && !vitAvailable
	}
	
	init(context: ModelContext, health: any HealthDataProviding) {
		self.context = context
		self.health = health
		self.quests = QuestStore(context: context)
		refresh()
	}
	
	// MARK: Sync
	
	func sync(fromStart: Bool = false) async {
		guard !isSyncing else { return }
		isSyncing = true
		defer { isSyncing = false }
		
		guard health.isAvailable else {
			healthAccess = .unavailable
			// without Health, quests are still issued and food quests can still close
			do {
				try reevaluate()
				try context.save()
			} catch {
				context.rollback()
				refresh()
			}
			return
		}
		healthAccess = await health.needsAuthorization() ? .needsRequest : .ready
		
		do {
			guard let profile = try context.fetch(FetchDescriptor<PlayerProfile>()).first else { return }
			let now = Date.now
			
			// until Health has given anything, read from the start every time, so access turned on later in Settings brings the full history
			let hasSessions = try context.fetchCount(FetchDescriptor<SessionSignal>()) > 0
			let hasDays = try context.fetchCount(FetchDescriptor<DailySignal>()) > 0
			if fromStart || !(hasSessions || hasDays) {
				profile.healthAnchors = [:]
				profile.signalsThrough = nil
			}
			
			let update = try await health.newSamples(since: profile.healthAnchors)
			try record(update.samples)
			profile.healthAnchors = update.anchors
			
			let calendar = Calendar.current
			let start = profile.signalsThrough
				.flatMap { calendar.date(byAdding: .day, value: -Self.rereadDays, to: calendar.startOfDay(for: $0)) }
				?? HealthHistory.start(before: now, calendar: calendar)
			try store(try await health.days(from: start, to: now))
			profile.signalsThrough = now
			if let dateOfBirth = health.dateOfBirth() {
				profile.dateOfBirth = dateOfBirth
			}

			try reevaluate()
			try context.save()
			lastSyncError = nil
		} catch {
			context.rollback()
			lastSyncError = error.localizedDescription
			refresh()
		}
	}
	
	func connectHealth() async {
		try? await health.requestAuthorization()
		await sync(fromStart: true)
	}
	
	private func record(_ samples: [HealthSample]) throws {
		let ledger = Set(try context.fetch(FetchDescriptor<XPEvent>()).map(\.sourceID))
		for event in XPAwarder.events(for: samples, existing: ledger) {
			context.insert(event)
		}

		var known = Set(try context.fetch(FetchDescriptor<SessionSignal>()).map(\.workoutID))
		for sample in samples where sample.kind == .workout && sample.end > sample.start {
			guard known.insert(sample.id.uuidString).inserted else { continue }
			context.insert(SessionSignal(sample: sample))
		}
	}
	
	/// Adds new days and replaces re read ones
	private func store(_ days: [HealthDay]) throws {
		let stored = Dictionary(try context.fetch(FetchDescriptor<DailySignal>()).map { ($0.day, $0) },
								uniquingKeysWith: { first, _ in first })
		for day in days {
			if let signal = stored[day.day] {
				signal.update(from: day)
			} else {
				context.insert(DailySignal(day))
			}
		}
	}
	
	// MARK: Evaluation
	
	/// Awards XP for closed nights and pillar days, recalculates Level, the stats and the rank, writes the StatState cache, then issues and closes quests
	func reevaluate() throws {
		let ledger = try load()
		let dayInputs = inputs(for: ledger)
		let existing = Set(ledger.events.map(\.sourceID))
		let awards = XPAwarder.nightEvents(for: ledger.days, existing: existing) + XPAwarder.pillarEvents(for: dayInputs, existing: existing)
		for event in awards {
			context.insert(event)
		}
		apply(events: ledger.events + awards, inputs: dayInputs)
		
		for state in try context.fetch(FetchDescriptor<StatState>()) {
			guard let result = statResults[state.key] else { continue }
			state.value = result.value
			state.updateStatPeak(value: result.peak)
			state.lastQualifyingInput = result.lastQualifying
			state.computedThrough = .now
		}
		
		ledger.profile?.setRank(RankEvaluator.rank(level: level, stats: stats, vitAvailable: vitAvailable))
		
		let standing = QuestGenerator.Standing(rank: ledger.profile?.rank, values: stats, peaks: statResults.mapValues(\.peak), vitAvailable: vitAvailable)
		questProgress = try quests.update(for: standing)
	}
	
	func refresh() {
		guard let ledger = try? load() else { return }
		apply(events: ledger.events, inputs: inputs(for: ledger))
		questProgress = (try? quests.progress()) ?? [:]
	}
	
	private struct Ledger {
		let profile: PlayerProfile?
		let events: [XPEvent]
		let sessions: [SessionSignal]
		let days: [DailySignal]
	}
	
	private func load() throws -> Ledger {
		Ledger(
			profile: try context.fetch(FetchDescriptor<PlayerProfile>()).first,
			events: try context.fetch(FetchDescriptor<XPEvent>()),
			sessions: try context.fetch(FetchDescriptor<SessionSignal>()),
			days: try context.fetch(FetchDescriptor<DailySignal>())
		)
	}
	
	private func inputs(for ledger: Ledger) -> [DayInput] {
		let foodDays = Set(ledger.events.filter { $0.source == .foodDay }.map {
			Calendar.current.startOfDay(for: $0.timestamp)
		})
		return SignalBuilder.build(
			sessions: ledger.sessions,
			days: ledger.days,
			foodDays: foodDays,
			dateOfBirth: ledger.profile?.dateOfBirth)
	}
	
	private func apply(events: [XPEvent], inputs: [DayInput]) {
		totalXP = events.reduce(0) { $0 + $1.value }
		
		let results = StatEngine.replay(inputs, through: .now)
		vitAvailable = StatEngine.vitAvailable(inputs)
		statResults = results
		
		var values: [StatKey: Double] = [.str: 0, .agi: 0, .will: 0]
		for (key, result) in results where key != .vit || vitAvailable {
			values[key] = result.value
		}
		stats = values
	}
}
