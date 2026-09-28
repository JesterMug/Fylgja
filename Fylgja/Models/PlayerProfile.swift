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
	var rankRaw: String
	var name: String?
	var demoMode: Bool = false
	
	var rank: Rank {
		get { Rank( rawValue: rankRaw ) ?? .E }
		set { rankRaw = newValue.rawValue }
	}
		
	init(createdAt: Date = .now, name: String?) {
		self.id = UUID()
		self.awakeningDate = nil
		self.createdAt = createdAt
		self.name = name
		self.rankRaw = Rank.E.rawValue
	}
}
