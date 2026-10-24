//
//  QuestHistory.swift
//  Fylgja
//
//  Created by JesterMug on 22/10/2026.
//

import Foundation

enum QuestHistory {
	struct Group: Identifiable {
		let id: Date	// the day or the week's first day
		let title: String
		let quests: [Quest]
		
		var closed: Int {
			quests.filter { $0.state == .completed }.count
		}
	}
	
	static func groups(for quests: [Quest], now: Date = .now, calendar: Calendar = .current) -> [Group] {
		let today = calendar.startOfDay(for: now)
		// newest day first, and each day in the order its quests were issued
		let sorted = quests.sorted { $0.issuedFor == $1.issuedFor ? $0.order < $1.order : $0.issuedFor > $1.issuedFor }
		
		var groups: [Group] = []
		let todays = sorted.filter { calendar.isDate($0.issuedFor, inSameDayAs: today) }
		if !todays.isEmpty {
			groups.append(Group(id: today, title: "Today", quests: todays))
		}
		
		let earlier = Dictionary(grouping: sorted.filter { $0.issuedFor < today }) { quest in
			calendar.dateInterval(of: .weekOfYear, for: quest.issuedFor)?.start ?? calendar.startOfDay(for: quest.issuedFor)
		}
		for week in earlier.keys.sorted(by: >) {
			groups.append(Group(id: week, title: title(forWeek: week, today: today, calendar: calendar), quests: earlier[week] ?? []))
		}
		return groups
	}
	
	private static func title(forWeek start: Date, today: Date, calendar: Calendar) -> String {
		if calendar.isDate(start, equalTo: today, toGranularity: .weekOfYear) {
			return "Earlier this week"
		}
		return "Week of \(start.formatted(.dateTime.day().month(.wide)))"
	}
}
