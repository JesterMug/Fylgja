//
//  RankGlyph.swift
//  Fylgja
//
//  Created by JesterMug on 1/10/2026.
//

import SwiftUI

struct RankGlyph: View {
	let rank: Rank?
	@ScaledMetric private var size: CGFloat
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	
	init(rank: Rank?, size: CGFloat = 60) {
		self.rank = rank
		_size = ScaledMetric(wrappedValue: size)
	}
	
	private var ink: AnyShapeStyle {
		rank == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tint)
	}
	
	var body: some View {
		ZStack {
			hexagon(filled: true)
				.frame(width: size * 0.8)
				.foregroundStyle(Color.cardFill)
			hexagon(filled: false)
				.frame(width: size * 0.8)
				.fontWeight(.light)
				.foregroundStyle(ink)
			hexagon(filled: false)
				.frame(width: size)
				.fontWeight(.thin)
				.foregroundStyle(ink)
				.symbolEffect(.rotate.byLayer, options: .nonRepeating, isActive: rank != nil && !reduceMotion)
			Text(rank?.rawValue ?? "?")
				.font(.system(size: size * 0.5, weight: .bold, design: .monospaced))
				.foregroundStyle(ink)
		}
		.frame(width: size, height: size * 1.12)
		.accessibilityElement()
		.accessibilityLabel(rank.map { "Rank \($0.rawValue)" } ?? "Unranked")
	}
	
	private func hexagon(filled: Bool) -> some View {
		Image(systemName: filled ? "hexagon.fill" : "hexagon")
			.resizable()
			.scaledToFit()
	}
}

#Preview {
	HStack(spacing: 24) {
		RankGlyph(rank: .C)
		RankGlyph(rank: nil, size: 34)
	}
	.padding()
}
