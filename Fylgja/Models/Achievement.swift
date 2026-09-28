//
//  Achievement.swift
//  Fylgja
//
//  Created by JesterMug on 27/9/2026.
//

import Foundation
import SwiftData

@Model
final class Achievement {
	@Attribute(.unique) var key: String
	var title: String
	var unlockedAt: Date
	var qualifyingSourceID: String?
	var skill: Skill?
	
	init(key: String, title: String, unlockedAt: Date, qualifyingSourceID: String? = nil) {
		self.key = key
		self.title = title
		self.unlockedAt = unlockedAt
		self.qualifyingSourceID = qualifyingSourceID
	}
}
