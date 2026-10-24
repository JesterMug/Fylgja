//
//  ProgressRing.swift
//  Fylgja
//
//  Created by JesterMug on 21/10/2026.
//

import SwiftUI

struct ProgressRing<Label: View>: View {
	let fraction: Double
	var lineWidth: CGFloat = 14
	@ViewBuilder var label: Label
	
	var body: some View {
		ZStack {
			Circle()
				.stroke(.tint.opacity(0.2), lineWidth: lineWidth)
			Circle()
				.trim(from: 0, to: min(max(fraction, 0), 1))
				.stroke(.tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
				.rotationEffect(.degrees(-90))
				.animation(.default, value: fraction)
			label
		}
		.padding(lineWidth / 2)
	}
}

#Preview {
	ProgressRing(fraction: 0.7) {
		Text("14")
			.font(.largeTitle.bold())
	}
	.frame(width: 180, height: 180)
}
