//
//  DayStrip.swift
//  Fylgja
//
//  Created by JesterMug on 10/10/2026.
//

import SwiftUI

struct DayStrip: View {
	@Binding var selection: Date
	var dayCount = 7
	
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize
	
	private var days: [Date] {
		let calendar = Calendar.current
		let today = calendar.startOfDay(for: .now)
		return (0..<dayCount).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
	}
	
    var body: some View {
		Group {
			if dynamicTypeSize.isAccessibilitySize {
				Picker("Day", selection: $selection) {
					ForEach(days, id: \.self) { day in
						Text(day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
							.tag(day)
					}
				}
				.padding(.horizontal, 16)
				.padding(.vertical, 8)
			} else {
				HStack(spacing: 2) {
					ForEach(days, id: \.self) { dayButton($0) }
				}
				.padding(6)
				.sensoryFeedback(.selection, trigger: selection)
			}
		}
		.background(Color.cardFill, in: .rect(cornerRadius: 22))
		.overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(Color.hairline, lineWidth: 0.5) }
    }
	
	private func dayButton(_ day: Date) -> some View {
		let isSelected = Calendar.current.isDate(day, inSameDayAs: selection)
		return Button {
			selection = day
		} label: {
			VStack(spacing: 4) {
				Text(day.formatted(.dateTime.weekday(.abbreviated)).uppercased())
					.font(.caption2.monospaced())
					.tracking(1)
					.foregroundStyle(isSelected ? .primary : .secondary)
				Text(day.formatted(.dateTime.day()))
					.font(.title3.weight(isSelected ? .bold : .regular))
					.monospacedDigit()
			}
			.frame(maxWidth: .infinity, minHeight: 58)
			.contentShape(.rect)
			.background(isSelected ? Color.accentColor.opacity(0.16): .clear, in: .rect(cornerRadius: 16))
		}
		.buttonStyle(.plain)
		.accessibilityLabel(day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
		.accessibilityAddTraits(isSelected ? .isSelected : [])
	}
}
