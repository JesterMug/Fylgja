//
//  StatMeter.swift
//  Fylgja
//
//  Created by JesterMug on 1/10/2026.
//

import SwiftUI

struct StatMeter: View {
	let key: StatKey
	let value: Double?
	let result: StatResult?
	let ranked: Bool
	let nextGate: RankEvaluator.Gate?
	
	@ScaledMetric(relativeTo: .title) private var valueSize = 30
	
	var body: some View {
		VStack(alignment: .leading, spacing: 10) {
			HStack(spacing: 6) {
				Text(key.rawValue.uppercased())
					.font(.footnote.monospaced())
					.tracking(2)
					.foregroundStyle(.secondary)
				if ranked && isDecaying {
					Badge(text: "RETAINED", style: .accent)
				}
			}
			
			if let value {
				HStack(alignment: .lastTextBaseline, spacing: 4) {
					Text(Int(value.rounded()), format: .number)
						.font(.system(size: valueSize, weight: .bold))
						.monospacedDigit()
						.contentTransition(.numericText())
						.lineLimit(1)
						.minimumScaleFactor(0.6)
					if ranked { trendArrow }
				}
				if ranked {
					rankedFooter(value: value)
				} else {
					changeFooter
				}
			} else {
				VStack(alignment: .leading, spacing: 6) {
					Text("Needs Apple Watch")
						.font(.headline)
						.foregroundStyle(.secondary)
					Text("Starts from your first recorded night")
						.font(.subheadline)
						.foregroundStyle(.secondary)
				}
			}
		}
		.padding(.horizontal, 14)
		.padding(.vertical, 16)
		.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
		.background {
			if value == nil {
				RoundedRectangle(cornerRadius: 18)
					.strokeBorder(Color.hairline, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
			} else {
				RoundedRectangle(cornerRadius: 18).fill(Color.cardFill)
			}
		}
		.accessibilityElement(children: .ignore)
		.accessibilityLabel(key.title)
		.accessibilityValue(spokenValue)
	}
	
	// MARK: Parts
	
	private var isDecaying: Bool { result?.isDecaying ?? false }
	private var peak: Double { result?.peak ?? (value ?? 0) }
	private var weekChange: Double { result?.change(overDays: 7) ?? 0 }
	private var monthChange: Double { result?.change(overDays: 28) ?? 0 }
	
	@ViewBuilder private var trendArrow: some View {
		if isDecaying {
			Image(systemName: "arrow.down").font(.footnote.bold()).foregroundStyle(.orange)
		} else if weekChange >= 1 {
			Image(systemName: "arrow.up").font(.footnote.bold()).foregroundStyle(.green)
		}
	}
	
	@ViewBuilder private func rankedFooter(value: Double) -> some View {
		if let gate = nextGate {
			let met = value >= gate.minimum
			CapsuleBar(fraction: value / gate.minimum,
					   retained: isDecaying ? peak / gate.minimum : nil,
					   height: 6)
			HStack(spacing: 6) {
				if met {
					Image(systemName: "checkmark").foregroundStyle(.green)
					Text("\(gate.rank.rawValue) \(Int(gate.minimum)) MET")
				} else {
					Text(shortfallText(value: value, gate: gate))
				}
			}
			.font(.caption.monospaced())
			.tracking(1)
			.foregroundStyle(.secondary)
		} else {
			CapsuleBar(fraction: peak > 0 ? value / peak : 0, height: 6)
			Text("PEAK \(Int(peak.rounded()))")
				.font(.caption.monospaced())
				.tracking(1)
				.foregroundStyle(.secondary)
		}
	}
	
	private func shortfallText(value: Double, gate: RankEvaluator.Gate) -> String {
		let short = Int((gate.minimum - value).rounded(.up))
		var text = "\(short) TO \(gate.rank.rawValue)"
		if Int(peak.rounded()) > Int(value.rounded()) {
			text += " · PEAK \(Int(peak.rounded()))"
		}
		return text
	}
	
	private var changeFooter: some View {
		let change = Int(monthChange.rounded())
		return HStack(spacing: 6) {
			if change > 0 {
				Image(systemName: "arrow.up").foregroundStyle(.green)
				Text("+\(change) IN 28 DAYS")
			} else if change < 0 {
				Image(systemName: "arrow.down").foregroundStyle(.orange)
				Text("\(change) IN 28 DAYS")
			} else {
				Text("SAME AS 28 DAYS AGO")
			}
		}
		.font(.caption.monospaced())
		.tracking(1)
		.foregroundStyle(.secondary)
	}
	
	private var spokenValue: String {
		guard let value else { return "Needs Apple Watch. Starts from your first recorded night." }
		let number = Int(value.rounded())
		guard ranked else {
			let change = Int(monthChange.rounded())
			if change == 0 { return "\(number). Same as 28 days ago." }
			return "\(number). \(change > 0 ? "Up" : "Down") \(abs(change)) in 28 days."
		}
		var parts = ["\(number)"]
		if isDecaying { parts.append("Fading. Peak \(Int(peak.rounded()))") }
		if let gate = nextGate {
			parts.append(value >= gate.minimum
						 ? "Rank \(gate.rank.rawValue) minimum met"
						 : "Next rank needs \(Int(gate.minimum))")
		}
		return parts.joined(separator: ". ") + "."
	}
}
