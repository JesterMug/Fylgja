//
//  ProductConfirmView.swift
//  Fylgja
//
//  Created by JesterMug on 10/10/2026.
//

import SwiftUI

struct ProductConfirmView: View {
	
	private enum Measure: Hashable {
		case servings
		case amount
	}
	let product: FoodProduct
	let day: Date
	let onSaved: () -> Void
	
	@Environment(FoodLogStore.self) private var food
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@State private var measure = Measure.servings
	@State private var servings = 1.0
	@State private var amountText: String
	@State private var time: Date
	@State private var saveFailed = false
	@State private var didSave = false
	@FocusState private var isAmountFocused: Bool
	
	init(product: FoodProduct, day: Date, onSaved: @escaping () -> Void) {
		self.product = product
		self.day = day
		self.onSaved = onSaved
		_amountText = State(initialValue: Self.text(for: product.amountPerServing))
		_time = State(initialValue: FoodLogStore.entryDate(for: day))
	}
	
	private var servingsText: String {
		servings.formatted(.number.precision(.fractionLength(0...2)))
	}
	
	private var eatenAmount: Double? {
		switch measure {
		case .servings:
			return product.amountPerServing * servings
		case .amount:
			guard let typed = try? Double(amountText, format: .number), typed > 0 else {
				return nil
			}
			return typed
		}
	}
	
	private var nutrientsHeader: String {
		switch measure {
		case .servings:
			return servings == 1 ? "Per serving" : "For \(servingsText) servings"
		case .amount:
			return eatenAmount.map { "For \(Self.text(for: $0)) \(product.unit.symbol)" } ?? "Per serving"
		}
	}
	
	private var isToday: Bool {
		Calendar.current.isDateInToday(day)
	}
	
	private var timeRange: ClosedRange<Date> {
		let calendar = Calendar.current
		let start = calendar.startOfDay(for: day)
		let endOfDay = calendar.date(byAdding: .day, value: 1, to: start)?.addingTimeInterval(-60) ?? start
		return start...max(start, min(endOfDay, .now))
	}
	
    var body: some View {
		let values = product.nutrients(amount: eatenAmount ?? product.amountPerServing)
		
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
				Picker("Measure", selection: $measure) {
					Text("Servings").tag(Measure.servings)
					Text(product.unit == .grams ? "Grams" : "Millilitres").tag(Measure.amount)
				}
				.pickerStyle(.segmented)
				
				switch measure {
				case .servings:
					servingsStepper
				case .amount:
					amountField
				}
				
				DatePicker("Time", selection: $time, in: timeRange, displayedComponents: .hourAndMinute)
			}
			.listRowBackground(Color.cardFill)
			
			Section {
				ForEach(Nutrient.allCases, id: \.self) { nutrient in
					nutrientRow(nutrient, value: values[nutrient])
				}
				.listRowBackground(Color.cardFill)
			} header: {
				Text(nutrientsHeader)
					.font(.headline)
					.foregroundStyle(.primary)
					.textCase(nil)
			} footer: {
				VStack(alignment: .leading, spacing: 16) {
					if product.per100.missingCount > 0 {
						Label {
							Text(LocalizedStringKey("\(missingSentence) [Add them to Open Food Facts](https://world.openfoodfacts.org/product/\(product.barcode))"))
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
					.disabled(didSave || eatenAmount == nil)
			}
			ToolbarItemGroup(placement: .keyboard) {
				Spacer()
				Button("Done") {
					isAmountFocused = false
				}
			}
		}
		.onChange(of: measure) { _, newMeasure in
			if newMeasure == .amount {
				amountText = Self.text(for: product.amountPerServing * servings)
			}
		}
		.sensoryFeedback(.success, trigger: didSave)
		.sensoryFeedback(.error, trigger: saveFailed) { _, failed in
			failed
		}
    }
		
	private var servingsStepper: some View {
		Stepper(value: $servings, in: 0.25...20, step: 0.25) {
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
	
	private var amountField: some View {
		LabeledContent("Amount") {
			HStack(spacing: 4) {
				TextField("0", text: $amountText)
					.keyboardType(.decimalPad)
					.multilineTextAlignment(.trailing)
					.font(.body.monospacedDigit())
					.focused($isAmountFocused)
				Text(product.unit.symbol)
					.foregroundStyle(.secondary)
			}
		}
		.onAppear {
			isAmountFocused = true
		}
	}
	
	private var totalAmount: String {
		"\(Self.text(for: product.amountPerServing * servings)) \(product.unit.symbol)"
	}
	
	private static func text(for amount: Double) -> String {
		amount.formatted(.number.precision(.fractionLength(0...1)))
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
		guard !didSave, let amount = eatenAmount else { return }
		saveFailed = false
		do {
			switch measure {
			case .servings:
				try food.log(product, servings: servings, at: time)
			case .amount:
				try food.log(product, amount: amount, at: time)
			}
			didSave = true
			onSaved()
		} catch {
			saveFailed = true
		}
	}
}
