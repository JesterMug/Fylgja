//
//  RankGlyph.swift
//  Fylgja
//
//  Created by JesterMug on 1/10/2026.
//

import SwiftUI

struct RankGlyph: View {
	let rank: Rank
	@ScaledMetric private var size = 71
	@ScaledMetric(relativeTo: .title) private var letterSize = 30
	
	var body: some View {
		Text(rank.rawValue)
			.font(.system(size: letterSize).bold().monospaced())
			.frame(width: size, height: size)
			.overlay(
				Image(systemName: "hexagon")
					.resizable()
					.frame(width: size/1.61, height: (size*(136/120.66))/1.61)
					.foregroundStyle(.tint)
					.fontWeight(.light)
					.symbolEffect(.rotate.byLayer, options: .nonRepeating)
			)
			.overlay(
				Image(systemName: "hexagon")
					.resizable()
					.frame(width: size, height: size*(136/120.66))
					.foregroundStyle(.tint)
					.fontWeight(.thin)
					.symbolEffect(.rotate.counterClockwise.byLayer, options: .nonRepeating)
			)
			.accessibilityLabel("Rank \(rank.rawValue)")
	}
}
