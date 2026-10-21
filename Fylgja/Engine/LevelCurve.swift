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
	
	static func progress(forTotal xp: Int) -> LevelProgress {
		var level = 1
		var remaining = max(xp, 0)
		while remaining >= xpToNext(from: level) {
			remaining -= xpToNext(from: level)
			level += 1
		}
		return LevelProgress(level: level, into: remaining, needed: xpToNext(from: level))
	}
}

struct LevelProgress {
	let level: Int
	let into: Int	// XP earned in current level
	let needed: Int	// XP the current level costs
	
	var remaining: Int { needed - into } // What's left to next level
}
