//
//  RankRequirementsTests.swift
//  FylgjaTests
//
//  Created by JesterMug on 8/10/2026.
//

import Testing
@testable import Fylgja

@MainActor
struct RankRequirementsTests {
	let player: [StatKey: Double] = [.str: 231, .agi: 152, .vit: 118, .will: 214]
	let level = 14
	
    @Test func bListsLevelThenBothCounts() async throws {
		let b = try #require(RankEvaluator.gate(for: .B))
		let list = RankEvaluator.requirements(for: b, level: level, stats: player)
		#expect(list.map(\.label) == ["LEVEL 14/15", "THREE AT 150", "TWO AT 220"])
		#expect(list.map(\.met) == [false, true, false])
    }
	
	@Test func bShortfallNamesTheLevelAndTheStat() throws {
		let b = try #require(RankEvaluator.gate(for: .B))
		let sentence = RankEvaluator.shortfall(for: b, level: level, stats: player)
		#expect(sentence == "One more level and Willpower 6 short of 220.")
	}
	
	@Test func metGateHasNoShortfall() throws {
		let c = try #require(RankEvaluator.gate(for: .C))
		let list = RankEvaluator.requirements(for: c, level: level, stats: player)
		#expect(list.map(\.label) == ["LEVEL 9", "THREE AT 75", "TWO AT 110"])
		#expect(list.map(\.met) == [true, true, true])
		#expect(RankEvaluator.shortfall(for: c, level: level, stats: player) == nil)
	}
	
	@Test func aNeedsAllFour() throws {
		let a = try #require(RankEvaluator.gate(for: .A))
		let list = RankEvaluator.requirements(for: a, level: level, stats: player)
		#expect(list.map(\.label) == ["LEVEL 14/22", "ALL FOUR AT 250", "THREE AT 330"])
	}
	
	@Test func manyStatsShortAreCountedNotListed() throws {
		let a = try #require(RankEvaluator.gate(for: .A))
		let sentence = RankEvaluator.shortfall(for: a, level: level, stats: player)
		#expect(sentence == "8 more levels and four statistics to raise.")
	}
	
	@Test func sAlsoNeedsTheReassessment() throws {
		let s = try #require(RankEvaluator.gate(for: .S))
		let strong: [StatKey: Double] = [.str: 500, .agi: 500, .vit: 500, .will: 500]
		let list = RankEvaluator.requirements(for: s, level: 30, stats: strong)
		#expect(list.last?.label == "RE-ASSESS")
		#expect(list.last?.met == false)
		let sentence = RankEvaluator.shortfall(for: s, level: 30, stats: strong)
		#expect(sentence == "The assessment passed again.")
	}
	
	@Test func missingStatIsNamedNotCounted() throws {
		let d = try #require(RankEvaluator.gate(for: .D))
		let stats: [StatKey: Double] = [.str: 30, .agi: 30]
		let list = RankEvaluator.requirements(for: d, level: 4, stats: stats)
		#expect(list.map(\.met) == [true, false])
		let sentence = RankEvaluator.shortfall(for: d, level: 4, stats: stats)
		#expect(sentence == "Vitality not recorded yet.")
	}
}
