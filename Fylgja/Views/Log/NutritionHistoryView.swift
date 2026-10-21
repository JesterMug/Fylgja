//
//  NutritionHistoryView.swift
//  Fylgja
//
//  Created by JesterMug on 12/10/2026.
//

import SwiftUI
import SwiftData
import Charts

struct NutritionHistoryView: View {
	enum HistoryRange: Int, CaseIterable, Identifiable {
		case week = 7
		case month = 30
		case quarter = 90
		
		var id: Self { self }
		
		var title: String {
			switch self {
			case .week:
				return "7D"
			case .month:
				return "1M"
			case .quarter:
				return "3M"
			}
		}
		
		var heading: String {
			switch self {
			case .week:
				return "What the week shows"
			case .month:
				return "What the month shows"
			case .quarter:
				return "What the three months show"
			}
		}
	}
	
	private static let macros: [Nutrient] = [.protein, .carbohydrates, .fat]
	
	@Query private var entries: [FoodEntry]
	@State private var range = HistoryRange.week
	
	init() {
		let calendar = Calendar.current
		let start = calendar.date(byAdding: .day, value: 1 - HistoryRange.quarter.rawValue, to: calendar.startOfDay(for: .now)) ?? .distantPast
		_entries = Query(filter: #Predicate<FoodEntry> { $0.date >= start }, sort: \.date)
	}
	
    var body: some View {
		let foods = entries.map { LoggedFood(date: $0.date, nutrients: $0.nutrients ?? Nutrients()) }
		let history = NutritionHistory.days(range.rawValue, of: foods)
		let summary = NutritionSummary(history: history)
		
		List {
			Section {
				Picker("Range", selection: $range.animation()) {
					ForEach(HistoryRange.allCases) { range in
						Text(range.title).tag(range)
					}
				}
				.pickerStyle(.segmented)
			}
			.listRowBackground(Color.clear)
			.listRowInsets(EdgeInsets())
			
			if summary.loggedDays == 0 {
				Section {
					ContentUnavailableView("Nothing logged yet", systemImage: "chart.bar", description: Text("Foods you logged appear here, day by day."))
				}
				.listRowBackground(Color.clear)
			} else {
				Section {
					chart(history)
				}
				.listRowBackground(Color.cardFill)

				Section {
					ForEach(sentences(summary), id: \.self) { sentence in
						Text(sentence)
					}
				} header: {
					Text(range.heading)
						.font(.headline)
						.foregroundStyle(.primary)
						.textCase(nil)
				}
				.listRowBackground(Color.cardFill)
			}
		}
		.navigationTitle("Nutrition")
		.navigationBarTitleDisplayMode(.inline)
		.sensoryFeedback(.selection, trigger: range)
    }
	
	// MARK: Chart

	private func chart(_ history: [NutritionDay]) -> some View {
		Chart(history) { day in
			if day.isLogged {
				ForEach(Self.macros, id: \.self) { nutrient in
					BarMark(
						x: .value("Day", day.day, unit: .day),
						y: .value("Grams", day.totals[nutrient] ?? 0)
					)
					.foregroundStyle(by: .value("Nutrient", nutrient.title))
				}
			} else {
				PointMark(
					x: .value("Day", day.day, unit: .day),
					y: .value("Grams", 0)
				)
				.symbol(.circle)
				.symbolSize(30)
				.foregroundStyle(.secondary)
				.accessibilityLabel(day.day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
				.accessibilityValue("Not logged")
			}
		}
		.chartXAxis {
			if range == .week {
				AxisMarks(values: .stride(by: .day)) { _ in
					AxisValueLabel(format: .dateTime.weekday(.abbreviated), centered: true)
				}
			} else {
				AxisMarks(values: .automatic(desiredCount: 4)) { _ in
					AxisGridLine()
					AxisValueLabel(format: .dateTime.day().month(.abbreviated))
				}
			}
		}
		.chartYAxisLabel("Grams")
		.frame(height: 220)
		.padding(.vertical, 8)
	}

	
	// MARK: Sentences

	/// Plain description beneath the chart, and it also tells VoiceOver what the chart shows
	private func sentences(_ summary: NutritionSummary) -> [String] {
		var lines = ["You logged on \(Self.words(summary.loggedDays)) of the last \(Self.words(summary.days)) days."]
		if let protein = summary.averageProtein {
			lines.append("Protein averaged \(Nutrient.protein.formatted(protein)) on the days you logged.")
		}
		if let biggest = summary.biggestDay, let energy = biggest.totals.energyKcal {
			lines.append("\(dayName(biggest.day)) was the biggest day, at \(Nutrient.energy.formatted(energy)).")
		}
		if !summary.unloggedDays.isEmpty {
			lines.append(unloggedSentence(summary.unloggedDays))
		}
		return lines
	}

	private func unloggedSentence(_ days: [Date]) -> String {
		guard range == .week else {
			return days.count == 1 ? "One day has no entries." : "\(days.count) days have no entries."
		}
		let names = days.reversed().map { $0.formatted(.dateTime.weekday(.wide)) }
		let list = ListFormatter.localizedString(byJoining: names)
		return names.count == 1 ? "\(list) has no entries." : "\(list) have no entries."
	}

	private func dayName(_ day: Date) -> String {
		range == .week
			? day.formatted(.dateTime.weekday(.wide))
			: day.formatted(.dateTime.weekday(.wide).day().month(.wide))
	}

	private static func words(_ number: Int) -> String {
		number <= 10 ? NumberFormatter.localizedString(from: number as NSNumber, number: .spellOut) : number.formatted()
	}
}
