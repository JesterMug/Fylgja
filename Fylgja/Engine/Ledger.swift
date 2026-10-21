//
//  Ledger.swift
//  Fylgja
//
//  Created by JesterMug on 9/10/2026.
//

import Foundation

struct LedgerRow: Identifiable {
	enum Kind {
		case gain
		case fade
		case noCredit
	}
	
	let id: Int
	let kind: Kind
	let title: String
	let detail: String
	let source: String?
	let working: String	// the arithmetic that turns the input into the change
	let change: Double
}

struct LedgerDay: Identifiable {
	let day: Date
	let value: Double
	let change: Double
	let rows: [LedgerRow]
	
	var id: Date { day }
}

enum Ledger {
	static let smallestShownChange = 0.005
	
	static func days(for key: StatKey, result: StatResult) -> [LedgerDay] {
		let params = StatEngine.params(for: key)
		return result.history.reversed().compactMap { day in
			var rows = inputRows(for: day, params: params)
			if day.decayed >= smallestShownChange {
				rows.append(fadeRow(for: day, key: key, id: rows.count))
			}
			guard !rows.isEmpty else { return nil }
			return LedgerDay(day: day.day, value: day.value, change: day.value - day.valueBefore, rows: rows)
		}
	}
	
	/// One row per input that day
	private static func inputRows(for day: StatDay, params: StatParams) -> [LedgerRow] {
		let eased = StatEngine.softCap(day.raw, cap: params.softCap)
		let returns = StatEngine.s0 / (StatEngine.s0 + day.valueBefore)
		
		return day.notes.enumerated().map { index, note in
			guard note.raw > 0, day.raw > 0, day.gain > 0 else {
				return LedgerRow(id: index, kind: .noCredit, title: note.title, detail: note.detail, source: note.source, working: "", change: 0)
			}
			let share = note.raw / day.raw
			let noteEased = eased * share
			var working = noteEased < note.raw * 0.99 ? "\(format(note.raw)) eased to \(format(noteEased))" : format(note.raw)
			working += " × \(format(returns)) at \(Int(day.valueBefore.rounded()))"
			if day.retraining {
				working += " × \(StatEngine.retrainingBonus.formatted())"
			}
			return LedgerRow(id: index, kind: .gain, title: note.title, detail: note.detail,
							 source: note.source, working: working, change: day.gain * share)
		}
	}
	
	private static func fadeRow(for day: StatDay, key: StatKey, id: Int) -> LedgerRow {
		let detail: String
		if let days = day.daysSinceQualifying {
			detail = "\(days) \(days == 1 ? "day" : "days") without \(qualifyingDay(for: key))"
		} else {
			detail = "Waiting for \(qualifyingDay(for: key))"
		}
		let above = day.valueBefore + day.gain - day.floor
		let working = "above floor \(Int(day.floor.rounded())): \(format(above, digits: 1)) → \(format(above - day.decayed, digits: 1))"
		return LedgerRow(id: id, kind: .fade, title: "Fading", detail: detail, source: nil, working: working, change: -day.decayed)
	}
	
	static func qualifyingDay(for key: StatKey) -> String {
		switch key {
		case .str:
			"a strength session"
		case .agi:
			"a cardio session or \(Int(SignalBuilder.qualifyingSteps).formatted()) steps"
		case .vit:
			"a \(Int(SignalBuilder.qualifyingSleepHours))-hour night"
		case .will:
			"a two-pillar day"
		}
	}
	
	private static func format(_ value: Double, digits: Int = 2) -> String {
		value.formatted(.number.precision(.fractionLength(digits)))
	}
}
