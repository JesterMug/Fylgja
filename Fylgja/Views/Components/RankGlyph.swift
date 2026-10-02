//
//  RankGlyph.swift
//  Fylgja
//
//  Created by JesterMug on 1/10/2026.
//

import SwiftUI

struct RankGlyph: View {
	let rank: Rank
	@ScaledMetric private var size = 56
	
	var body: some View {
		Text(rank.rawValue)
			.font(.title.bold().monospaced())
			.frame(width: size, height: size)
			.overlay(Circle().strokeBorder(Color.accentColor, lineWidth: 3))
			.accessibilityLabel("Rank \(rank.rawValue)")
	}
}
