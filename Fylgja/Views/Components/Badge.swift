//
//  Badge.swift
//  Fylgja
//
//  Created by JesterMug on 5/10/2026.
//

import SwiftUI

struct Badge: View {
	
	enum Style {
		case neutral
		case accent
	}
	
	enum Size {
		case regular
		case large
	}
	
	let text: String
	var style: Style = .neutral
	var size: Size = .regular
	
	var body: some View {
		Text(text)
			.font((size == .large ? Font.caption : Font.caption2).weight(.semibold).monospaced())
			.tracking(1)
			.foregroundStyle(style == .accent ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
			.padding(.horizontal, size == .large ? 8 : 7)
			.padding(.vertical, 2)
			.background(style == .accent ? AnyShapeStyle(.tint.opacity(0.12)) : AnyShapeStyle(Color.panelFill), in: .capsule)
			.overlay {
				Capsule().strokeBorder(style == .accent ? AnyShapeStyle(.tint.opacity(0.5)) : AnyShapeStyle(Color.hairline))
			}
	}
}
