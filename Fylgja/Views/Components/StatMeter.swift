//
//  StatMeter.swift
//  Fylgja
//
//  Created by JesterMug on 1/10/2026.
//

import SwiftUI

struct StatMeter: View {
	let key: StatKey
	let value: Int?
	
	var body: some View {
		VStack(alignment: .leading, spacing: 6) {
			Text(key.rawValue.uppercased())
				.font(.caption.bold())
				.foregroundStyle(.secondary)
			if let value {
				Text(value, format: .number)
					.font(.title.bold())
					.monospacedDigit()
					.contentTransition(.numericText())
				ProgressView(value: Double(value), total: 99)
			} else {
				Text("–")
					.font(.title.bold())
					.foregroundStyle(.secondary)
				Text("No recovery data yet")
					.font(.caption)
					.foregroundStyle(.secondary)
			}
		}
		.padding()
		.frame(maxWidth: .infinity, alignment: .leading)
		.background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 14))
		.accessibilityElement(children: .combine)
		.accessibilityLabel(key.title)
		.accessibilityValue(value.map { "\($0) out of 99" } ?? "Unavailable")
	}
}
