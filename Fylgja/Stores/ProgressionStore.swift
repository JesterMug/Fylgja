//
//  ProgressionStore.swift
//  Fylgja
//
//  Created by JesterMug on 30/9/2026.
//

import Foundation
import SwiftData
import Observation

@Observable
final class ProgressionStore {
	let health: any HealthDataProviding
	private let context: ModelContext
	
	private(set) var totalXP: Int = 0
	private(set) var isSyncing: Bool = false
	private(set) var lastSyncError: String?
	private(set) var stats: [StatKey: Int]  = [:]
	private var recovery = RecoverySummary(averageHRV: nil, averageRHR: nil)
	
	var level: Int {
		LevelCurve.level(forTotal: totalXP)
	}
	
	init(context: ModelContext, health: any HealthDataProviding) {
		self.context = context
		self.health = health
		refresh()
	}
	
	func sync() async {
		guard !isSyncing else { return }
		isSyncing = true
		defer { isSyncing = false }
		
		do {
			guard let profile = try context.fetch(FetchDescriptor<PlayerProfile>()).first else { return }
			let update = try await health.newSamples(since: profile.healthAnchors)
			let existing = Set(try context.fetch(FetchDescriptor<XPEvent>()).map(\.sourceID))
			for event in XPAwarder.events(for: update.samples, existing: existing) {
				context.insert(event)
			}
			profile.healthAnchors = update.anchors
			// since vit is optional, the missing data shouldn't fail the sync
			recovery = (try? await health.recoverySummary(days: 28)) ?? recovery
			try applyProgress(to: profile)
			
			try context.save()
			lastSyncError = nil
		} catch {
			context.rollback()
			lastSyncError = error.localizedDescription
		}
		refresh()
	}
	
	func refresh() {
		let events = (try? context.fetch(FetchDescriptor<XPEvent>())) ?? []
		totalXP = events.reduce(0) { $0 + $1.value }
		stats = StatCalculator.values(events: events, recovery: recovery, now: .now)
	}
	
	private func applyProgress(to profile: PlayerProfile) throws {
		refresh()
		
		let states = try context.fetch(FetchDescriptor<StatState>())
		for state in states {
			if let value = stats[state.key] {
				state.updateStatPeak(value: Double(value))
			}
		}
		profile.rank = RankEvaluator.rank(level: level, stats: stats)
	}
}
