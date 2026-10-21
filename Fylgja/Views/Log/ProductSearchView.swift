//
//  ProductSearchView.swift
//  Fylgja
//
//  Created by JesterMug on 12/10/2026.
//

import SwiftUI

struct ProductSearchView: View {
	let onFound: (FoodProduct) -> Void
	
	@Environment(FoodLogStore.self) private var food
	@State private var model = ProductSearchModel()
	@State private var chosen: ProductSearchResult?
	@FocusState private var isSearchFocused: Bool
	
    var body: some View {
		List {
			if let problem = model.openProblem {
				Section {
					LookupProblemRow(problem: problem)
				}
			}
			statusSection
			if !model.results.isEmpty {
				resultsSection
			}
		}
		.overlay {
			emptyState
		}
		.navigationTitle("Find a food")
		.navigationBarTitleDisplayMode(.inline)
		.searchable(text: $model.query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Food or brand")
		.searchFocused($isSearchFocused)
		.onSubmit(of: .search) {
			model.submit(using: food)
		}
		.onAppear {
			if model.phase == .idle {
				isSearchFocused = true
			}
		}
		// The chosen row is looked up as its own task, so leaving the screen mid lookup cancels it
		.task(id: chosen) {
			guard let chosen else { return }
			if let product = await model.open(chosen, using: food) {
				onFound(product)
			}
			self.chosen = nil
		}
		.animation(.default, value: model.results)
		.sensoryFeedback(.warning, trigger: model.phase) { _, newPhase in
			if case .rateLimited = newPhase { true } else { false }
		}
    }
	
	// MARK: Sections
	
	@ViewBuilder
	private var statusSection: some View {
		switch model.phase {
		case .idle, .results:
			EmptyView()
		case .searching:
			Section {
				HStack(spacing: 12) {
					ProgressView()
					Text("Searching...")
						.foregroundStyle(.secondary)
				}
			}
		case .offline:
			Section {
				Label("No internet connection, so only foods you've logged before are shown.", systemImage: "wifi.slash")
			}
		case .rateLimited(let until):
			Section {
				rateLimited(until: until)
				if AddFoodSheet.canScan {
					NavigationLink(value: FoodRoute.scan) {
						Label("Scan instead", systemImage: "barcode")
					}
				}
			}
		case .failed:
			Section {
				Label("Failed to reach Open Food Facts. Try again later.", systemImage: "exclamationmark.icloud")
			}
		}
	}
	
	private func rateLimited(until: Date) -> some View {
		VStack(alignment: .leading, spacing: 6) {
			Label("Too many frequent searches", systemImage: "hourglass")
				.font(.headline)
			RetryCountdown(until: until) { seconds in
				if seconds > 0 && AddFoodSheet.canScan {
					Text("Open Food Facts allows ten searches a minute and you have used them. Try again in ^[\(seconds) second](inflect: true), or scan the barcode, which has a different limit.")
				} else if seconds > 0 {
					Text("Open Food Facts allows ten searches a minute and you have used them. Try again in ^[\(seconds) second](inflect: true).")
				} else {
					Text("You can now search again.")
				}
			}
			.font(.subheadline)
			.foregroundStyle(.secondary)
		}
		.padding(.vertical, 4)
		.accessibilityElement(children: .combine)
	}
	
	private var resultsSection: some View {
		Section {
			ForEach(model.results) { result in
				Button {
					chosen = result
				} label: {
					ProductSearchRow(result: result, isOpening: chosen?.barcode == result.barcode)
				}
				.tint(.primary)
				.disabled(chosen != nil)
			}
		} header: {
			Text("^[\(model.results.count) result](inflect: true)")
		} footer: {
			if AddFoodSheet.canScan {
				Text("Not here? Scan the barcode instead.")
			}
		}
	}
	
	@ViewBuilder
	private var emptyState: some View {
		if model.results.isEmpty {
			switch model.phase {
			case .idle:
				ContentUnavailableView("Find a food", systemImage: "magnifyingglass", description: Text("Type a food or brand, then press search."))
			case .results:
				ContentUnavailableView.search(text: model.searchedFor)
			default:
				EmptyView()
			}
		}
	}
}

private struct ProductSearchRow: View {
	let result: ProductSearchResult
	let isOpening: Bool
	
	private var energy: String {
		result.per100.energyKcal.map {
			"\(Nutrient.energy.formatted($0)) / 100 \(result.unit.symbol)"
		} ?? "–"
	}
	
	var body: some View {
		HStack(spacing: 12) {
			VStack(alignment: .leading, spacing: 3) {
				HStack(alignment: .firstTextBaseline, spacing: 8) {
					Text(result.name)
						.font(.body.weight(.semibold))
					if result.isCached {
						Badge(text: "CACHED")
					}
				}
				if let brand = result.brand {
					Text(brand)
						.font(.subheadline)
						.foregroundStyle(.secondary)
				}
			}
			
			Spacer(minLength: 8)
			
			if isOpening {
				ProgressView()
			} else {
				VStack(alignment: .trailing, spacing: 6) {
					Text(energy)
						.font(.subheadline.monospacedDigit())
						.foregroundStyle(.secondary)
					CompletenessPips(recorded: result.recordedMainValues, total: ProductSearchResult.mainNutrients.count)
				}
			}
		}
		.padding(.vertical, 4)
		.accessibilityElement(children: .combine)
	}
}

/// How complete a product's nutrition is before it's chosen, one pip per main value.
 private struct CompletenessPips: View {
	 let recorded: Int
	 let total: Int
	 
	 @ScaledMetric private var size = 7.0
	 
	 private var colour: Color {
		 if recorded == total {
			 .positive
		 } else if recorded >= total / 2 {
			 .caution
		 } else {
			 .negative
		 }
	 }
	 
	 var body: some View {
		 HStack(spacing: 3) {
			 ForEach(0..<total, id: \.self) { index in
				 Circle()
					 .fill(index < recorded ? colour : .clear)
					 .overlay(Circle().strokeBorder(colour, lineWidth: 1))
					 .frame(width: size, height: size)
			 }
		 }
		 .accessibilityElement(children: .ignore)
		 .accessibilityLabel("\(recorded) of \(total) main values recorded")
	 }
}
