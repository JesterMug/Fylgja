//
//  ProductConfirmView.swift
//  Fylgja
//
//  Created by JesterMug on 10/10/2026.
//

import SwiftUI

struct ProductConfirmView: View {
	let product: FoodProduct
	let day: Date
	let onSaved: () -> Void
	
	@Environment(FoodLogStore.self) private var food
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@State private var servings = 1.0
	@State private var saveFailed = false
	@State private var didSave = false
	
	private var servingsText: String {
		servings.formatted(.number.precision(.fractionLength(0...1)))
	}
	
	private var isToday: Bool {
		Calendar.current.isDateInToday(day)
	}
	
    var body: some View {
		let values = product.nutrients(servings: servings)
		
		List {
			Section {
				VStack(alignment: .leading, spacing: 6) {
					Text(product.name)
						.font(.title2.bold())
					HStack(spacing: 8) {
						if let brand = product.brand {
							Text(brand)
								.foregroundStyle(.secondary)
						}
						
						if !isToday {
							Label("Adds to \(day.formatted(.dateTime.weekday(.wide).day().month(.wide)))", systemImage: "calendar")
								.font(.subheadline)
								.foregroundStyle(.secondary)
						}
					}
					.accessibilityElement(children: .combine)
				}
			}
			.listRowBackground(Color.clear)
			.listRowInsets(EdgeInsets(top: 8, leading: 4, bottom: 8, trailing: 4))
			
			Section {
				servingsStepper
					.listRowBackground(Color.cardFill)
			}
			
			Section {
				ForEach(Nutrient.allCases, id: \.self) { nutrient in
					nutrientRow(nutrient, value: values[nutrient])
				}
				.listRowBackground(Color.cardFill)
			} header: {
				Text(servings == 1 ? "Per serving" : "For \(servingsText) servings")
					.font(.headline)
					.foregroundStyle(.primary)
					.textCase(nil)
			} footer: {
				VStack(alignment: .leading, spacing: 16) {
					if product.per100.missingCount > 0 {
						Label {
							Text(LocalizedStringKey("\(missingSentence) [Add them to Open Food Facts] (https://world.openfoodfacts.org/product/\(product.barcode))"))
						} icon: {
							Image(systemName: "info.circle")
						}
					}
					Text("Data from Open Food Facts")
						.frame(maxWidth: .infinity)
				}
				.padding(.top, 8)
			}
			
			if saveFailed {
				Section {
					Label("Couldn't save this food. Try again.", systemImage: "exclamationmark.triangle")
				}
			}
		}
		.navigationTitle("Confirm")
		.navigationBarTitleDisplayMode(.inline)
		.toolbar {
			ToolbarItem(placement: .confirmationAction) {
				Button("Save", action: save)
					.disabled(didSave)
			}
		}
    }
		
	private var servingsStepper: some View {
		Stepper(value: $servings, in: 0.5...20, step: 0.5) {
			VStack(alignment: .leading, spacing: 2) {
				Text("\(servingsText) × \(product.servingDescription)")
					.font(.headline)
					.monospacedDigit()
					.contentTransition(.numericText(value: servings))
				Text(totalAmount)
					.font(.subheadline)
					.foregroundStyle(.secondary)
					.monospacedDigit()
			}
		}
		.animation(reduceMotion ? nil : .snappy, value: servings)
		.sensoryFeedback(.selection, trigger: servings)
		.accessibilityLabel("Servings")
		.accessibilityValue("\(servingsText), \(totalAmount)")
	}
	
	private var totalAmount: String {
		"\((product.amountPerServing * servings).formatted(.number.precision(.fractionLength(0...1))))\(product.unit.symbol)"
	}
	
	private func nutrientRow(_ nutrient: Nutrient, value: Double?) -> some View {
		LabeledContent {
			if let value {
				Text(nutrient.formatted(value))
					.font(.body.monospaced())
					.foregroundStyle(.primary)
			} else {
				Text("Not recorded")
					.foregroundStyle(.secondary)
			}
		} label: {
			Text(nutrient.title)
				.foregroundStyle(value == nil ? .secondary : .primary)
		}
	}
		
	private var missingSentence: String {
		let count = product.per100.missingCount
		let number = NumberFormatter.localizedString(from: count as NSNumber, number: .spellOut).capitalized
		return count == 1 ? "One value isn't recorded." : "\(number) values aren't recorded."
	}
	
	private func save() {
		guard !didSave else { return }
		
		do {
			try food.log(product, servings: servings, at: FoodLogStore.entryDate(for: day))
			didSave = true
			onSaved()
		} catch {
			saveFailed = true
		}
	}
}
