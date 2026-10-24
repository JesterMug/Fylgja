//
//  QuestRow.swift
//  Fylgja
//
//  Created by JesterMug on 5/10/2026.
//

import SwiftUI

struct QuestRow: View {
	let title: String
	let detail: String
	let stat: StatKey
	let progress: Double
	
	var body: some View {
		VStack(alignment: .leading, spacing: 14) {
			HStack(alignment: .top, spacing: 12) {
				VStack(alignment: .leading, spacing: 2) {
					Text(title)
						.font(.headline)
					Text(detail)
						.font(.subheadline)
						.foregroundStyle(.secondary)
				}
				Spacer(minLength: 0)
				Badge(text: stat.rawValue.uppercased(), style: .accent)
			}
			HStack(spacing: 12) {
				CapsuleBar(fraction: progress, height: 3)
				Text(progress, format: .percent.precision(.fractionLength(0)))
					.font(.caption2.monospaced())
					.foregroundStyle(.secondary)
					.contentTransition(.numericText())
			}
		}
		.padding(.horizontal, 14)
		.padding(.vertical, 16)
		.background(Color.cardFill, in: .rect(cornerRadius: 22))
		.accessibilityElement(children: .ignore)
		.accessibilityLabel("\(title). \(stat.title).")
		.accessibilityValue("\(detail). \(Int((progress * 100).rounded())) percent.")
		.animation(.default, value: progress)
	}
}

extension QuestRow {
	init(_ display: QuestDisplay) {
		self.init(title: display.quest.objective, detail: display.detail, stat: display.quest.targetStat, progress: display.fraction)
	}
}

#Preview {
	QuestRow(title: "Twenty mindful minutes", detail: "14 of 20 minutes recorded", stat: .vit, progress: 0.7)
		.padding()
}
