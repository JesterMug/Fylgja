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

extension RankEvaluator {
	
	struct Requirement: Identifiable {
		let label: String
		let spoken: String	// read by voiceover
		let met: Bool
		
		var id: String { label }
	}
	
	static func gate(for rank: Rank) -> Gate? {
		gates.first { $0.rank == rank }
	}
	
	/// The gate's conditions in order: level, the stat minimum, the plus requirement, then the re-assessment
	static func requirements(for gate: Gate, level: Int, stats: [StatKey: Double], reassessmentPassed: Bool = false) -> [Requirement] {
		var list: [Requirement] = []
		let levelMet = level >= gate.level
		let levelLabel = levelMet ? "LEVEL \(gate.level)" : "LEVEL \(level)/\(gate.level)"
		list.append(Requirement(label: levelLabel, spoken: "level \(gate.level)", met: levelMet))
		
		list.append(statRequirement(count: gate.count, value: gate.minimum, stats: stats))
		if gate.highCount > 0 {
			list.append(statRequirement(count: gate.highCount, value: gate.highValue, stats: stats))
		}
		
		if gate.needsReassessment {
			list.append(Requirement(label: "RE-ASSESS", spoken: "the assessment passed again", met: reassessmentPassed))
		}
		return list
	}
	
	static func shortfall(for gate: Gate, level: Int, stats: [StatKey: Double], reassessmentPassed: Bool = false) -> String? {
		var parts: [String] = []
		let levelsToGo = gate.level - level
		if levelsToGo == 1 {
			parts.append("one more level")
		} else if levelsToGo > 1 {
			parts.append("\(levelsToGo) more levels")
		}
		
		var targets: [StatKey: Double] = [:]
		
		for key in statsBelow(gate.minimum, needed: gate.count, stats: stats) {
			targets[key] = gate.minimum
		}
		
		for key in statsBelow(gate.highValue, needed: gate.highCount, stats: stats) {
			targets[key] = gate.highValue
		}
		
		if targets.count > 2 {
			parts.append("\(word(for: targets.count)) statistics to raise")
		} else {
			for key in StatKey.allCases {
				guard let target = targets[key] else { continue }
				if let value = stats[key] {
					let short = max(Int(target) - Int(value.rounded()), 1)
					parts.append("\(key.title) \(short) short of \(Int(target))")
				} else {
					parts.append("\(key.title) not recorded yet")
				}
			}
		}
		
		if gate.needsReassessment && !reassessmentPassed {
			parts.append("the assessment passed again")
		}
		
		if parts.isEmpty {
			return nil
		}
		let sentence = parts.formatted(.list(type: .and))
		return sentence.prefix(1).uppercased() + sentence.dropFirst() + "."
	}
	
	private static func statRequirement(count: Int, value: Double, stats: [StatKey: Double]) -> Requirement {
		let amount = count == StatKey.allCases.count ? "all four" : word(for: count)
		let reached = StatKey.allCases.filter { (stats[$0] ?? 0) >= value }.count
		return Requirement(label: "\(amount) at \(Int(value))".uppercased(), spoken: "\(amount) statistics at \(Int(value))", met: reached >= count)
	}
	
	private static func statsBelow(_ value: Double, needed: Int, stats: [StatKey: Double]) -> [StatKey] {
		let highestFirst = StatKey.allCases.sorted { (stats[$0] ?? 0) > (stats[$1] ?? 0) }
		return highestFirst.prefix(needed).filter { (stats[$0] ?? 0) < value }
	}
	
	private static func word(for number: Int) -> String {
		switch number {
		case 1:
			"one"
		case 2:
			"two"
		case 3:
			"three"
		case 4:
			"four"
		default:
			"\(number)"
		}
	}
}
