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
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@State private var day = Calendar.current.startOfDay(for: .now)
	@State private var sheet: AddFoodSheet.Start?
	@State private var lastActive = Date.now
	@State private var addOptionsShown = false
	
	var body: some View {
		DayLogList(day: $day)
			.contentMargins(.bottom, 80, for: .scrollContent)
			.overlay {
				if addOptionsShown {
					Color.black.opacity(0.5)
						.ignoresSafeArea()
						.contentShape(.rect)
						.onTapGesture { hideAddOptions() }
						.accessibilityHidden(true)
						.transition(.opacity)
				}
			}
			.overlay(alignment: .bottomTrailing) {
				AddFoodButton(isExpanded: $addOptionsShown) { start in
					sheet = start
				}
				.padding(.horizontal, 20)
				.padding(.bottom, 8)
			}
			.onDisappear {
				addOptionsShown = false
			}
			.navigationTitle("Food")
			.toolbarTitleDisplayMode(.inlineLarge)
			.toolbar {
				ToolbarItem(placement: .topBarTrailing) {
					NavigationLink {
						NutritionHistoryView()
					} label: {
						Label("Nutrition History", systemImage: "chart.bar.fill")
					}
				}
			}
			.sheet(item: $sheet) { start in
				AddFoodSheet(start: start, day: day)
			}
			.onChange(of: scenePhase) { _, phase in
				guard phase == .active else { return }
				if !Calendar.current.isDate(lastActive, inSameDayAs: .now) {
					day = Calendar.current.startOfDay(for: .now)
				}
				lastActive = .now
			}
	}
	
	private func hideAddOptions() {
		withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .snappy) {
			addOptionsShown = false
		}
	}
}

/// A floating add button that unfolds into Scan and Search, or opens search straight away where the camera can't scan. Heavily modified version of this article: https://medium.com/@aguscahyono/building-a-floating-action-button-fab-menu-in-swiftui-from-basic-to-reusable-1d200c8bee6f
private struct AddFoodButton: View {
	@Binding var isExpanded: Bool
	let onChoose: (AddFoodSheet.Start) -> Void
	
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Namespace private var glass
	@ScaledMetric private var buttonSize = 56.0
	
	var body: some View {
		GlassEffectContainer(spacing: 20) {
			VStack(alignment: .trailing, spacing: 12) {
				if isExpanded {
					option(title: "Search", systemImage: "magnifyingglass", id: "search", start: .search)
					option(title: "Scan", systemImage: "barcode.viewfinder", id: "scan", start: .scan)
				}
				toggle
			}
		}
		.sensoryFeedback(.impact(weight: .light), trigger: isExpanded)
		.accessibilityAction(.escape) {
			setExpanded(false)
		}
	}
	
	private var toggle: some View {
		Button {
			if AddFoodSheet.canScan {
				setExpanded(!isExpanded)
			} else {
				onChoose(.search)
			}
		} label: {
			Image(systemName: "plus")
				.font(.title2.weight(.semibold))
				.foregroundStyle(.white)
				.rotationEffect(.degrees(isExpanded ? 45 : 0))
				.animation(.spring(duration: 0.35, bounce: 0.3), value: isExpanded)
				.frame(width: buttonSize, height: buttonSize)
				.contentShape(.circle)
		}
		.buttonStyle(.plain)
		.glassEffect(.regular.interactive(), in: .circle)
		.glassEffectID("toggle", in: glass)
		.accessibilityLabel(isExpanded ? "Close" : "Add food")
		.accessibilityHint(hint)
	}
	
	private var hint: String {
		guard AddFoodSheet.canScan else { return "Searches for a food by name" }
		return isExpanded ? "Hides the ways to add food" : "Shows the ways to add food"
	}
	
	private func option(title: String, systemImage: String, id: String, start: AddFoodSheet.Start) -> some View {
		Button {
			setExpanded(false)
			onChoose(start)
		} label: {
			Label(title, systemImage: systemImage)
				.font(.headline)
				.padding(.horizontal, 18)
				.padding(.vertical, 14)
				.contentShape(.capsule)
		}
		.buttonStyle(.plain)
		.glassEffect(.regular.interactive(), in: .capsule)
		.glassEffectID(id, in: glass)
		.glassEffectTransition(reduceMotion ? .materialize : .matchedGeometry)
	}
	
	private func setExpanded(_ expanded: Bool) {
		withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .snappy) {
			isExpanded = expanded
		}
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
				ToolbarItem(placement: .topBarLeading) {
					EditButton()
				}
			}
		}
		.environment(\.editMode, $editMode)
		.onChange(of: entries.isEmpty) { _, isEmpty in
			if isEmpty {
				withAnimation {
					editMode = .inactive
				}
			}
		}
		.alert("Couldn't delete this food", isPresented: $deleteFailed) {
			Button("OK", role: .cancel) {}
		} message: {
			Text("Try again.")
		}
	}
	
	// MARK: Sections
	
	private var countsSection: some View {
		Section {
			HStack(spacing: 14) {
				Image(systemName: dayCounts ? "checkmark.circle.fill" : "circle.dashed")
					.font(.title3.weight(.semibold))
					.foregroundStyle(dayCounts ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
					.contentTransition(.symbolEffect(.replace))
					.symbolEffect(.bounce, value: dayCounts)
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
				Text(AddFoodSheet.canScan ? "Scan a barcode or search by name to add what you ate." : "Search by name to add what you ate.")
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
				for entry in offsets.map({ entries[$0] }) {
					delete(entry)
				}
			}
		} header: {
			sectionHeader(isToday ? "Logged today" : "Logged on \(dayName)")
		}
	}
	
	/// The day's totals open nutrition history
	private var totalsSection: some View {
		let totals = Nutrients.total(of: entries.compactMap(\.nutrients))

		return Section {
			NavigationLink {
				NutritionHistoryView()
			} label: {
				ViewThatFits(in: .horizontal) {
					HStack(alignment: .top, spacing: 16) {
						totalTiles(totals)
					}
					VStack(alignment: .leading, spacing: 12) {
						totalTiles(totals)
					}
				}
				.frame(maxWidth: .infinity, alignment: .leading)
				.padding(.vertical, 4)
			}
			.accessibilityHint("Shows your nutrition history")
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
					.contentTransition(.numericText())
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
}

private struct EntryRow: View {
	let entry: FoodEntry
	
	/// The pack's own wording for one serving, otherwise the amount
	private var serving: String {
		if entry.servings == 1, let label = entry.item?.servingSizeLabel {
			return label
		}
		
		return "\(entry.amount.formatted(.number.precision(.fractionLength(0...1)))) \(entry.unit.symbol)"
	}
	
	private var details: String {
		[entry.item?.brand, serving, entry.date.formatted(date: .omitted, time: .shortened)]
			.compactMap { $0 }
			.joined(separator: " · ")
	}
	
	var body: some View {
		HStack(spacing: 12) {
			VStack(alignment: .leading, spacing: 3) {
				Text(entry.item?.name ?? "Food")
					.font(.body.weight(.semibold))
				Text(details)
					.font(.subheadline)
					.foregroundStyle(.secondary)
			}
			
			Spacer(minLength: 8)
			
			Text(entry.nutrients?.energyKcal.map { Nutrient.energy.formatted($0) } ?? "–")
				.font(.body.monospaced())
				.foregroundStyle(.secondary)
		}
		.padding(.vertical, 6)
		.accessibilityElement(children: .combine)
	}
}
