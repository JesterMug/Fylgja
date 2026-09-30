//
//  PlayerSetup.swift
//  Fylgja
//
//  Created by JesterMug on 30/9/2026.
//

import Foundation
import SwiftData

enum PlayerSetup {
	static func createIfNeeded(in context: ModelContext) throws {
		
		guard try context.fetchCount(FetchDescriptor<PlayerProfile>()) == 0 else {
			return
		}
		
		context.insert(PlayerProfile())
		
		let existing = Set(try context.fetch(FetchDescriptor<StatState>()).map(\.keyRaw))
		for key in StatKey.allCases where !existing.contains(key.rawValue) {
			context.insert(StatState(key: key))
		}
		
		try context.save()
	}
}
