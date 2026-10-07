//
//  AppModelTests.swift
//  FylgjaTests
//
//  Created by JesterMug on 7/10/2026.
//

import Testing
import Foundation
import SwiftData
@testable import Fylgja

@MainActor
struct AppModelTests {
	
	@Test func demoStartsWithOneProfileAndFourStats() async throws {
		let demo = try AppModel.makeDemo()
		let context = demo.container.mainContext
		#expect(try context.fetchCount(FetchDescriptor<PlayerProfile>()) == 1)
		#expect(try context.fetchCount(FetchDescriptor<StatState>()) == 4)
	}
	
	@Test func demoSyncFillsTheLedger() async throws {
		let demo = try AppModel.makeDemo()
		await demo.store.sync()
		#expect(demo.store.lastSyncError == nil)
		#expect(demo.store.totalXP > 0)
		#expect(demo.store.level > 1)
		#expect(demo.store.vitAvailable)
	}
}
