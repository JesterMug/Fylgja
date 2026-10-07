//
//  PlayerProfile.swift
//  Fylgja
//
//  Created by JesterMug on 27/9/2026.
//

import Foundation
import SwiftData

enum Rank: String, Codable, CaseIterable {
	case E, D, C, B, A, S
}

@Model
final class PlayerProfile {
	@Attribute(.unique) var id: UUID
	var createdAt: Date
	var awakeningDate: Date?
	var healthAnchors: [String: Data] = [:]
	var rankRaw: String?
	var previousRankRaw: String?
	var rankChangedAt: Date?
	var name: String?
	// When the daily Health signals were last read
	var signalsThrough: Date?
	var dateOfBirth: Date?
	
	var rank: Rank? {
		rankRaw.flatMap(Rank.init(rawValue:))
	}

	var previousRank: Rank? {
		previousRankRaw.flatMap(Rank.init(rawValue:))
	}

	init(createdAt: Date = .now) {
		self.id = UUID()
		self.awakeningDate = nil
		self.createdAt = createdAt
	}
	
	func setRank(_ newRank: Rank?, at date: Date = .now) {
		guard newRank != rank else { return }
		previousRankRaw = rankRaw
		rankRaw = newRank?.rawValue
		rankChangedAt = date
	}
}
