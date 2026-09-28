//
//  StatKey.swift
//  Fylgja
//
//  Created by JesterMug on 27/9/2026.
//

import Foundation

enum StatKey: String, Codable, CaseIterable {
	case str
	case agi
	case vit
	case will
	
	var title: String {
		switch self {
		case .str: return "Strength"
		case .agi: return "Agility"
		case .vit: return "Vitality"
		case .will: return "Willpower"
		}
	}
}
