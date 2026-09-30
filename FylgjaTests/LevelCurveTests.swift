//
//  LevelCurveTests.swift
//  FylgjaTests
//
//  Created by JesterMug on 30/9/2026.
//

import Testing
@testable import Fylgja

@MainActor
struct LevelCurveTests {

    @Test func firstLevelCosts120() async throws {
		#expect(LevelCurve.xpToNext(from: 1) == 120)
    }
	
	@Test func fifthLevelCosts1142() async throws {
		#expect(LevelCurve.xpToNext(from: 5) == 1142)
	}
	
	@Test func tenthLevelCosts3014() async throws {
		#expect(LevelCurve.xpToNext(from: 10) == 3014)
	}

	@Test func zeroXPisLevel1() async throws {
		#expect(LevelCurve.level(forTotal: 0) == 1)
	}
	
	@Test func xpRightUnderLevel2() async throws {
		#expect(LevelCurve.level(forTotal: 119) == 1)
	}
	
	@Test func exactXPForLevel2() async throws {
		#expect(LevelCurve.level(forTotal: 120) == 2)
	}
	
	@Test func exactXPforLevel5() async throws {
		#expect(LevelCurve.level(forTotal: 1832) == 5)
	}
	
	@Test func negativeXPDoesNotBreak() async throws {
		#expect(LevelCurve.level(forTotal: -50) == 1)
	}
}
