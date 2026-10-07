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
		let floor: Int
		let highCount: Int
		let highValue: Int
		let needsReassessment: Bool
	}
	
	static let gates: [Gate] = [
		Gate(rank: .D, level: 5, floor: 20, highCount: 0, highValue: 0, needsReassessment: false),
		Gate(rank: .C, level: 12, floor: 35, highCount: 2, highValue: 45, needsReassessment: false),
		Gate(rank: .B, level: 22, floor: 45, highCount: 2, highValue: 60, needsReassessment: false),
		Gate(rank: .A, level: 35, floor: 58, highCount: 3, highValue: 70, needsReassessment: false),
		Gate(rank: .S, level: 50, floor: 70, highCount: 3, highValue: 85, needsReassessment: true)
		]
	
	static func meets(_ gate: Gate, level: Int, stats: [StatKey: Int], reassessmentPassed: Bool) -> Bool {
		guard level >= gate.level else {
			return false
		}
		
		for key in StatKey.allCases {
			guard (stats[key] ?? 0) >= gate.floor else {
				return false
			}
		}
		
		guard stats.filter({ $0.value >= gate.highValue }).count >= gate.highCount else {
			return false
		}
		
		guard !gate.needsReassessment || reassessmentPassed else {
			return false
		}
		
		return true
	}
	
	static func rank(level: Int, stats: [StatKey: Int], reassessmentPassed: Bool = false) -> Rank {
		var current = Rank.E
		for gate in gates {
			guard meets(gate, level: level, stats: stats, reassessmentPassed: reassessmentPassed) else {
				break
			}
			current = gate.rank
		}
		return current
	}
}
