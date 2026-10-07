//
//  RankEvaluator.swift
//  Fylgja
//
//  Created by JesterMug on 2/10/2026.
//

import Foundation

enum RankEvaluator {
	struct Gate {
		let rank: Rank
		let level: Int
		let minimum: Double		// stat minimum
		let count: Int			// how many stats must reach it
		let highValue: Double	// the plus requirement
		let highCount: Int		// how many stats must it
		let needsReassessment: Bool
	}
	
	static let gates: [Gate] = [
		Gate(rank: .D, level: 4,  minimum: 25,  count: 3, highValue: 0,   highCount: 0, needsReassessment: false),
		Gate(rank: .C, level: 9,  minimum: 75,  count: 3, highValue: 110, highCount: 2, needsReassessment: false),
		Gate(rank: .B, level: 15, minimum: 150, count: 3, highValue: 220, highCount: 2, needsReassessment: false),
		Gate(rank: .A, level: 22, minimum: 250, count: 4, highValue: 330, highCount: 3, needsReassessment: false),
		Gate(rank: .S, level: 30, minimum: 350, count: 4, highValue: 480, highCount: 3, needsReassessment: true),
	]

	static func meets(_ gate: Gate, level: Int, stats: [StatKey: Double], reassessmentPassed: Bool) -> Bool {
		let values = StatKey.allCases.map { stats[$0] ?? 0 }
		return level >= gate.level && values.filter { $0 >= gate.minimum }.count >= gate.count && values.filter { $0 >= gate.highValue }.count >= gate.highCount && (!gate.needsReassessment || reassessmentPassed)
	}
	
	/// The highest gate met, climbing in order. nil means unranked, like when there's no recovery data yet
	static func rank(level: Int, stats: [StatKey: Double], vitAvailable: Bool, reassessmentPassed: Bool = false) -> Rank? {
		guard vitAvailable else { return nil }
		var current = Rank.E
		for gate in gates {
			guard meets(gate, level: level, stats: stats, reassessmentPassed: reassessmentPassed) else { break }
			current = gate.rank
		}
		return current
	}
	
	/// The gate above rank, which the stat meters fill toward. nil when unranked or at S
	static func nextGate(after rank: Rank?) -> Gate? {
		guard let rank, let index = Rank.allCases.firstIndex(of: rank) else { return nil }
		return gates.first { gate in
			(Rank.allCases.firstIndex(of: gate.rank) ?? 0) > index
		}
	}
}
