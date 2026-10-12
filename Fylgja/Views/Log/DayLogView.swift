//
//  DayLogView.swift
//  Fylgja
//
//  Created by JesterMug on 29/9/2026.
//

import SwiftUI
import SwiftData

struct DayLogView: View {
	@Environment(\.scenePhase) private var scenePhase
	@State private var day = Calendar.current.startOfDay(for: .now)
	@State private var isAdding = false
	@State private var lastActive = Date.now
	
	var body: some View {
		DayLogList(day: $day)
			.safeAreaInset(edge: .bottom, alignment: .trailing) {
				addButton
					.padding(.horizontal, 20)
					.padding(.bottom, 8)
			}
			.navigationTitle("Log")
			.toolbarTitleDisplayMode(.inlineLarge)
			.sheet(isPresented: $isAdding) {
				AddFoodView(day: day)
			}
			.onChange(of: scenePhase) { _, phase in
				guard phase == .active else { return }
				if !Calendar.current.isDate(lastActive, inSameDayAs: .now) {
					day = Calendar.current.startOfDay(for: .now)
				}
				lastActive = .now
			}
	}
	
	private var addButton: some View {
		Button {
			isAdding = true
		} label: {
			Label("Add", systemImage: "plus")
				.font(.headline)
				.padding(.horizontal, 4)
		}
		.buttonStyle(.glassProminent)
		.tint(.accentFill)
		.controlSize(.large)
	}
}

/// The selected day's entries and food XP
private struct DayLogList: View {
	@Binding var day: Date
	
	@Environment(FoodLogStore.self) private var food
	@Query private var entries: [FoodEntry]
	@Query private var foodDayAwards: [XPEvent]
	@State private var deleteFailed = false
	@State private var editMode = EditMode.inactive
	
	private static let shownTotals: [(title: String, nutrient: Nutrient)] = [
		("KCAL", .energy), ("PROTEIN", .protein), ("CARBS", .carbohydrates), ("FAT", .fat)
	]
	
	init(day: Binding<Date>) {
		_day = day
		let start = day.wrappedValue
		let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? start
		let source = XPSource.foodDay.rawValue
		_entries = Query(filter: #Predicate<FoodEntry> { $0.date >= start && $0.date < end }, sort: \.date)
		_foodDayAwards = Query(filter: #Predicate<XPEvent> {
			$0.sourceRaw == source && $0.timestamp >= start && $0.timestamp < end
		})
	}
	
	private var isToday: Bool {
		Calendar.current.isDateInToday(day)
	}
	
	private var dayName: String {
		day.formatted(.dateTime.weekday(.wide))
	}
	
	private var dayCounts: Bool {
		!foodDayAwards.isEmpty
	}
	
	var body: some View {
		List {
			Section {
				DayStrip(selection: $day)
			}
			.listRowInsets(EdgeInsets())
			.listRowBackground(Color.clear)
			
			countsSection
			
			if entries.isEmpty {
				emptySection
			} else {
				entriesSection
				totalsSection
			}
		}
		.toolbar {
			if !entries.isEmpty {
				ToolbarItem(placement: .topBarTrailing) {
					EditButton()
				}
			}
		}
		.environment(\.editMode, $editMode)
		.onChange(of: entries.isEmpty) {_, isEmpty in
			if isEmpty {
				withAnimation {
					editMode = .inactive
				}
			}
		}
		.alert("Couldn't delete this food", isPresented: $deleteFailed) {
			Button("OK", role: .cancel) {}
		} message: {
			Text("Try again")
		}
	}
	
	// MARK: Sections
	
	private var countsSection: some View {
		Section {
			HStack(spacing: 14) {
				Image(systemName: dayCounts ? "checkmark.circle.fill" : "circle.dashed")
					.font(.title3.weight(.semibold))
					.foregroundStyle(dayCounts ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
					.frame(width: 28)
					.accessibilityHidden(true)
				VStack(alignment: .leading, spacing: 2) {
					Text(countsTitle)
						.font(.headline)
					Text(countsDetail)
						.font(.subheadline)
						.foregroundStyle(.secondary)
				}
			}
			.padding(.vertical, 4)
			.accessibilityElement(children: .combine)
			.listRowBackground(dayCounts ? Color.accentColor.opacity(0.16) : Color.cardFill)
		}
	}
	
	private var countsTitle: String {
		switch (isToday, dayCounts) {
		case (true, true):
			"Today counts"
		case (true, false):
			"Today doesn't count yet"
		case (false, true):
			"\(dayName) counted"
		case (false, false):
			"\(dayName) didn't count"
		}
	}
	
	private var countsDetail: String {
		let xp = XPAwarder.foodDayXP
		switch (isToday, dayCounts) {
		case (true, true):
			return "+\(xp) XP. Today's food pillar is met"
		case (true, false):
			return "Log one food for today's food pillar"
		case (false, true):
			return "+\(xp) XP. The food pillar was met"
		case (false, false):
			return "Nothing was logged that day"
		}
	}
	
	private var emptySection: some View {
		Section {
			ContentUnavailableView {
				Label(isToday ? "Nothing logged today" : "Nothing logged on \(dayName)", systemImage: "fork.knife")
			} description: {
				Text("Add what you ate by its barcode.")
			}
			.listRowBackground(Color.clear)
		}
	}
	
	private var entriesSection: some View {
		Section {
			ForEach(entries) { entry in
				EntryRow(entry: entry)
					.listRowBackground(Color.cardFill)
			}
			.onDelete { offsets in
				for entry in offsets.map({ entries [$0] }) {
					delete(entry)
				}
			}
		} header: {
			sectionHeader(isToday ? "Logged Today" : "Logged on \(dayName)")
		}
	}
	
	private var totalsSection: some View {
		let totals = Self.totals(of: entries)
		
		return Section {
			ViewThatFits(in: .horizontal) {
				HStack(alignment: .top, spacing: 16) {
					totalTiles(totals)
				}
				VStack(alignment: .leading, spacing: 12) {
					totalTiles(totals)
				}
			}
			.frame(maxWidth: .infinity, alignment: .leading)
			.padding(.vertical, 6)
			.listRowBackground(Color.cardFill)
		} header: {
			sectionHeader(isToday ? "Today's total" : "\(dayName)'s total")
		}
	}
	
	@ViewBuilder
	private func totalTiles(_ totals: Nutrients) -> some View {
		ForEach(Self.shownTotals, id: \.title) { title, nutrient in
			VStack(alignment: .leading, spacing: 4) {
				Text(title)
					.font(.caption.monospaced())
					.tracking(1)
					.foregroundStyle(.secondary)
				Text(totals[nutrient].map { nutrient == .energy ? "\(Int($0.rounded()))" : nutrient.formatted($0) } ?? "–")
					.font(.title3.bold())
					.monospacedDigit()
			}
			.fixedSize()
			.accessibilityElement(children: .ignore)
			.accessibilityLabel(nutrient.title)
			.accessibilityValue(totals[nutrient].map { nutrient.formatted($0) } ?? "Not recorded")
		}
	}
	
	private func sectionHeader(_ title: String) -> some View {
		Text(title)
			.font(.headline)
			.foregroundStyle(.primary)
			.textCase(nil)
	}
	
	private func delete(_ entry: FoodEntry) {
		do {
			try food.delete(entry)
		} catch {
			deleteFailed = true
		}
	}
	
	/// Each nutrient summed over the entries that record it
	private static func totals(of entries: [FoodEntry]) -> Nutrients {
		var totals = Nutrients()
		for nutrient in Nutrient.allCases {
			let values = entries.compactMap { entry in
				entry.item?.per100[nutrient].map { $0 * entry.amount / 100 }
			}
			totals[keyPath: nutrient.keyPath] = values.isEmpty ? nil : values.reduce(0, +)
		}
		return totals
	}
}

private struct EntryRow: View {
	let entry: FoodEntry
	
	/// The pack's own wording for one serving, otherwise the amount
	private var serving: String {
		if entry.servings == 1, let label = entry.item?.servingSizeLabel {
			return label
		}
		
		return "\(entry.amount.formatted(.number.precision(.fractionLength(0...1))))\(entry.unit.symbol)"
	}
	
	private var energy: String? {
		entry.item?.energyKcal.map { Nutrient.energy.formatted($0 * entry.amount / 100) }
	}
	
	var body: some View {
		HStack(spacing: 12) {
			VStack(alignment: .leading, spacing: 3) {
				Text(entry.item?.name ?? "Food")
					.font(.body.weight(.semibold))
				Text([entry.item?.brand, serving].compactMap { $0 }.joined(separator: " · "))
					.font(.subheadline)
					.foregroundStyle(.secondary)
			}
			
			Spacer(minLength: 8)
			
			Text(energy ?? "–")
				.font(.body.monospaced())
				.foregroundStyle(.secondary)
		}
		.padding(.vertical, 6)
		.accessibilityElement(children: .combine)
	}
}
