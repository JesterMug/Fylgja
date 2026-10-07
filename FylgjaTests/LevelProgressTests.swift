//
//  LevelProgressTests.swift
//  FylgjaTests
//
//  Created by JesterMug on 7/10/2026.
//

import Testing
@testable import Fylgja

@MainActor
struct LevelProgressTests {

    @Test func remainingIsWhatsLeftOfTheLevel() {
		let progress = LevelCurve.progress(forTotal: 1_932)
		#expect(progress.level == 5)
		#expect(progress.into == 100)
		#expect(progress.needed == 1_142)
		#expect(progress.remaining == 1_042)
    }

}
