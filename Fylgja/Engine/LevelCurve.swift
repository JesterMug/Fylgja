//
//  LevelCurve.swift
//  Fylgja
//
//  Created by JesterMug on 30/9/2026.
//

import Foundation

enum LevelCurve {
	static func xpToNext(from level: Int) -> Int {
		return Int((120*pow(Double(level), 1.4)).rounded())
	}
	
	static func level(forTotal xp: Int) -> Int {
		var level: Int = 1
		var xpRemaining: Int = xp
		while xpRemaining >= xpToNext(from: level) {
			xpRemaining -= xpToNext(from: level)
			level += 1
		}
		return level
	}
}
