//
//  RankEvaluatorTests.swift
//  FylgjaTests
//
//  Created by JesterMug on 7/10/2026.
//

import Testing
@testable import Fylgja

@MainActor
struct RankEvaluatorTests {

	func all(_ value: Double) -> [StatKey: Double] {
		[.str: value, .agi: value, .vit: value, .will: value]
	}
	
	let lifter: [StatKey: Double] = [.str: 300, .vit: 160, .will: 230, .agi: 8]
	
    @Test func levelThreeWithHugeStatsIsE() async throws {
		#expect(RankEvaluator.rank(level: 3, stats: all(500), vitAvailable: true) == .E)
    }
	
	@Test func levelFourAllTwentyFiveIsD() {
		#expect(RankEvaluator.rank(level: 4, stats: all(25), vitAvailable: true) == .D)
	}
	
	@Test func threeOfFourAtTheMinimumIsEnoughForD() {
		let stats: [StatKey: Double] = [.str: 25, .agi: 25, .will: 25, .vit: 10]
		#expect(RankEvaluator.rank(level: 4, stats: stats, vitAvailable: true) == .D)
	}
	
	@Test func cNeedsTwoStatsAtOneHundredTen() {
		let two: [StatKey: Double] = [.str: 110, .agi: 110, .will: 75, .vit: 10]
		let one: [StatKey: Double] = [.str: 110, .agi: 75, .will: 75, .vit: 10]
		#expect(RankEvaluator.rank(level: 9, stats: two, vitAvailable: true) == .C)
		#expect(RankEvaluator.rank(level: 9, stats: one, vitAvailable: true) == .D)
	}
	
	@Test func lifterReachesBButNeverA() {
		#expect(RankEvaluator.rank(level: 15, stats: lifter, vitAvailable: true) == .B)
		#expect(RankEvaluator.rank(level: 22, stats: lifter, vitAvailable: true) == .B)
	}
	
	@Test func sNeedsTheReassessment() {
		#expect(RankEvaluator.rank(level: 30, stats: all(500), vitAvailable: true) == .A)
		#expect(RankEvaluator.rank(level: 30, stats: all(500), vitAvailable: true, reassessmentPassed: true) == .S)
	}
	
	@Test func noRecoveryDataMeansUnranked() {
		#expect(RankEvaluator.rank(level: 50, stats: all(1_000), vitAvailable: false) == nil)
	}
	
	@Test func nextGateIsTheRankAbove() {
		#expect(RankEvaluator.nextGate(after: .C)?.rank == .B)
		#expect(RankEvaluator.nextGate(after: .C)?.minimum == 150)
		#expect(RankEvaluator.nextGate(after: .E)?.rank == .D)
		#expect(RankEvaluator.nextGate(after: .S) == nil)
		#expect(RankEvaluator.nextGate(after: nil) == nil)
	}
}
