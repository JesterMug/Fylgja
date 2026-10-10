//
//  LedgerView.swift
//  Fylgja
//
//  Created by JesterMug on 9/10/2026.
//

import SwiftUI

struct LedgerView: View {
	let key: StatKey
	
	@Environment(ProgressionStore.self) private var store
	@ScaledMetric(relativeTo: .largeTitle) private var valueSize = 40
	
    var body: some View {
		let days = store.statResults[key].map { Ledger.days(for: key, result: $0) } ?? []
		
		ScrollView {
			LazyVStack(alignment: .leading, spacing: 16) {
				header
				if days.isEmpty {
					ContentUnavailableView {
						Label("Nothing recorded yet", systemImage: "list.bullet.rectangle")
					} description: {
						Text("Days that change \(key.title) appear here.")
					}
				} else {
					ForEach(days) { daySection($0) }
				}
			}
			.padding(.horizontal, 20)
			.padding(.top, 6)
			.padding(.bottom, 20)
		}
		.navigationTitle("Ledger")
		.navigationBarTitleDisplayMode(.inline)
    }
	
	private var header: some View {
		HStack(alignment: .firstTextBaseline, spacing: 10) {
			Text(Int((store.stats[key] ?? 0).rounded()), format: .number)
				.font(.system(size: valueSize, weight: .bold))
				.monospacedDigit()
			Text("\(key.title) · day by day")
				.font(.caption.monospaced())
				.textCase(.uppercase)
				.tracking(1.4)
				.foregroundStyle(.secondary)
		}
		.padding(.horizontal, 4)
		.accessibilityElement(children: .ignore)
		.accessibilityLabel(key.title)
		.accessibilityValue("\(Int((store.stats[key] ?? 0).rounded())). Day by day.")
	}
	
	private func daySection(_ day: LedgerDay) -> some View {
		VStack(alignment: .leading, spacing: 8) {
			Text(day.day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
				.font(.subheadline.weight(.semibold))
				.padding(.horizontal, 4)
				.accessibilityAddTraits(.isHeader)
			VStack(spacing: 0) {
				ForEach(day.rows) { row in
					LedgerRowView(row: row)
					if row.id != day.rows.last?.id {
						Divider()
					}
				}
			}
			.padding(.horizontal, 14)
			.background(Color.cardFill, in: .rect(cornerRadius: 22))
			.overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(Color.hairline, lineWidth: 0.5) }
		}
	}
}

private struct LedgerRowView: View {
	let row: LedgerRow
	
	var body: some View {
		HStack(alignment: .top, spacing: 12) {
			VStack(alignment: .leading, spacing: 3) {
				Text(row.title)
					.font(.subheadline.weight(.medium))
				if !row.detail.isEmpty {
					Text(row.detail)
						.font(.caption.monospaced())
						.foregroundStyle(.secondary)
				}
				if let source = row.source {
					Text(source)
						.font(.caption2.monospaced())
						.foregroundStyle(.secondary)
				}
				Text(row.working)
					.font(.caption2.monospaced())
					.foregroundStyle(.secondary)
			}
			Spacer(minLength: 8)
			Text(row.change, format: .number.precision(.fractionLength(digits)).sign(strategy: .always()))
				.font(.subheadline.monospaced().weight(.semibold))
				.foregroundStyle(row.kind == .gain ? Color.positive : Color.caution)
		}
		.padding(.vertical, 12)
		.accessibilityElement(children: .ignore)
		.accessibilityLabel(row.title)
		.accessibilityValue(spokenValue)
	}
	
	private var digits: Int {
		abs(row.change) < 0.05 ? 2 : 1
	}
	
	private var spokenValue: String {
		let amount = abs(row.change).formatted(.number.precision(.fractionLength(digits)))
		let direction = row.kind == .gain ? "Up \(amount)" : "Down \(amount)"
		return [direction, row.detail].filter { !$0.isEmpty }.joined(separator: ". ") + "."
	}
}

