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
		case positive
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
			.foregroundStyle(ink)
			.padding(.horizontal, size == .large ? 8 : 7)
			.padding(.vertical, 2)
			.background(fill, in: .capsule)
			.overlay {
				Capsule().strokeBorder(outline)
			}
	}
	
	private var ink: AnyShapeStyle {
		switch style {
		case .neutral: AnyShapeStyle(.secondary)
		case .accent: AnyShapeStyle(.tint)
		case .positive: AnyShapeStyle(.green)
		}
	}
	
	private var fill: AnyShapeStyle {
		switch style {
		case .neutral: AnyShapeStyle(Color.panelFill)
		case .accent: AnyShapeStyle(.tint.opacity(0.12))
		case .positive: AnyShapeStyle(.green.opacity(0.12))
		}
	}
	
	private var outline: AnyShapeStyle {
		switch style {
		case .neutral: AnyShapeStyle(Color.hairline)
		case .accent: AnyShapeStyle(.tint.opacity(0.5))
		case .positive: AnyShapeStyle(.green.opacity(0.4))
		}
	}
}
