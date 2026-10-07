//
//  StatCalculator.swift
//  Fylgja
//
//  Created by JesterMug on 30/9/2026.
//

import Foundation

enum StatCalculator {
	static let windowDays = 28.0
	static let halfLifeDays = 14.0
	static let weightedDaysInWindow = halfLifeDays / log(2.0) * (1 - pow(0.5, windowDays / halfLifeDays))
	static let strReferencePerWeek = 135.0   // strength on 2+ days a week about 2 × 45 min at intensity 0.75
	static let agiReferencePerWeek = 300.0   // 150 min moderate aerobic a week at intensity 1.0, based on WHO
	static let sleepTargetPerWeek = 294.0    // 7 h sleep × 7 nights ÷ 10 min per XP
	// Placeholders for personal baselines
	static let referenceHRV = 60.0
	static let referenceRestingHR = 60.0
	
	static func values(events: [XPEvent], recovery: RecoverySummary, now: Date) -> [StatKey: Int] {
		let recent = events.filter {
			let age = daysAgo($0.timestamp, now)
			return age >= 0 && age < windowDays
		}
		var result: [StatKey: Int] = [:]
		
		result[.str] = score(trainingScore(weekly: weeklyXP(recent, stat: .str, now: now), reference: strReferencePerWeek))
		result[.agi] = score(trainingScore(weekly: weeklyXP(recent, stat: .agi, now: now), reference: agiReferencePerWeek))
		
		var vitParts: [Double] = []
		let vitWeekly = weeklyXP(recent, stat: .vit, now: now)
		if vitWeekly > 0 { vitParts.append(min(vitWeekly / sleepTargetPerWeek, 1)) }
		if let hrv = recovery.averageHRV { vitParts.append(min(hrv / referenceHRV, 1)) }
		if let rhr = recovery.averageRHR, rhr > 0 { vitParts.append(min(referenceRestingHR / rhr, 1)) }
		if !vitParts.isEmpty {
			result[.vit] = score(vitParts.reduce(0, +) / Double(vitParts.count))
		}
		
		var pillarsByDay: [Date: Set<Pillar>] = [:]
		for event in recent {
			guard let p = pillar(for: event.source) else { continue }
			pillarsByDay[Calendar.current.startOfDay(for: event.timestamp), default: []].insert(p)
		}
		let fullDays = pillarsByDay.values.filter { $0.count >= 2 }.count
		result[.will] = score(min(Double(fullDays) / windowDays, 1))
		
		return result
	}
	
	static func daysAgo(_ date: Date, _ now: Date) -> Double {
		now.timeIntervalSince(date) / 86_400
	}
	
	static func weightedXP(_ events: [XPEvent], stat: StatKey, now: Date) -> Double {
		events.filter { $0.statKey == stat }
			.reduce(0) { $0 + Double($1.value) * pow(0.5, daysAgo($1.timestamp, now) / halfLifeDays) }
	}
	
	static func weeklyXP(_ events: [XPEvent], stat: StatKey, now: Date) -> Double {
		weightedXP(events, stat: stat, now: now) * 7 / weightedDaysInWindow
	}
	
	static func trainingScore(weekly: Double, reference: Double) -> Double {
		1 - pow(0.5, weekly / reference)
	}
	
	static func score(_ fraction: Double) -> Int { Int((fraction * 99).rounded()) }

	static func pillar(for source: XPSource) -> Pillar? {
		switch source {
		case .workout: .training
		case .sleep, .mindful: .recovery
		case .foodDay: .food
		case .consistency: nil
		}
	}
}

enum Pillar {
	case training
	case recovery
	case food
}
