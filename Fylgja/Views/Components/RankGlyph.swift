//
//  RankGlyph.swift
//  Fylgja
//
//  Created by JesterMug on 1/10/2026.
//

import SwiftUI

struct RankGlyph: View {
	enum Tone {
		case active
		case muted
	}
	
	let rank: Rank?
	let tone: Tone
	@ScaledMetric private var size: CGFloat
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	
	init(rank: Rank?, size: CGFloat = 80, tone: Tone = .active) {
		self.rank = rank
		self.tone = tone
		_size = ScaledMetric(wrappedValue: size)
	}
	
	private var ink: AnyShapeStyle {
		rank == nil || tone == .muted ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tint)
	}
	
	var body: some View {
		ZStack {
			hexagon(filled: true)
				.frame(width: size * 0.73)
				.foregroundStyle(Color.cardFill)
			hexagon(filled: false)
				.frame(width: size * 0.73)
				.fontWeight(.ultraLight)
				.foregroundStyle(ink)
			hexagon(filled: false)
				.frame(width: size)
				.fontWeight(.thin)
				.foregroundStyle(ink)
				.symbolEffect(.rotate.byLayer, options: .nonRepeating, isActive: rank != nil && tone == .active && !reduceMotion)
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
