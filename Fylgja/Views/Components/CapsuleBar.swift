//
//  CapsuleBar.swift
//  Fylgja
//
//  Created by JesterMug on 5/10/2026.
//

import SwiftUI

struct CapsuleBar: View {
	let fraction: Double
	var retained: Double? = nil
	var height: CGFloat = 10
	
	var body: some View {
		GeometryReader { geometry in
			let width = geometry.size.width
			let filled = min(max(fraction, 0), 1)
			ZStack(alignment: .leading) {
				Capsule().fill(Color.hairline)
				if let retained, retained > filled {
					HatchStripes()
						.fill(.tint.opacity(0.55))
						.frame(width: width * min(retained, 1))
						.clipShape(Capsule())
				}
				if filled > 0 {
					Capsule()
						.fill(.tint)
						.frame(width: max(width * filled, height))
				}
			}
		}
		.frame(height: height)
		.accessibilityHidden(true)
	}
}

struct HatchStripes: Shape {
	var spacing: CGFloat = 6
	
	func path(in rect: CGRect) -> Path {
		var path = Path()
		var x = -rect.height
		while x < rect.width {
			path.move(to: CGPoint(x: x, y: rect.maxY))
			path.addLine(to: CGPoint(x: x + rect.height, y: rect.minY))
			path.addLine(to: CGPoint(x: x + rect.height + spacing / 2, y: rect.minY))
			path.addLine(to: CGPoint(x: x + spacing / 2, y: rect.maxY))
			path.closeSubpath()
			x += spacing
		}
		return path
	}
}
