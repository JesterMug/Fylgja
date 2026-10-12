//
//  AddFoodView.swift
//  Fylgja
//
//  Created by JesterMug on 10/10/2026.
//

import SwiftUI

struct AddFoodView: View {
	let day: Date
	
	@Environment(FoodLogStore.self) private var food
	@Environment(\.dismiss) private var dismiss
	@State private var barcode = ""
	@State private var message: String?
	@State private var product: FoodProduct?
	@State private var lookup: Task<Void, Never>?
	@FocusState private var isFieldFocused: Bool
	
	private var isLooking: Bool {
		lookup != nil
	}
	
    var body: some View {
		NavigationStack {
			Form {
				Section {
					TextField("Barcode", text: $barcode)
						.keyboardType(.numberPad)
						.font(.body.monospacedDigit())
						.focused($isFieldFocused)
				} footer: {
					Text("Type the numbers printed under the barcode")
				}
				
				Section {
					Button(action: startLookup) {
						HStack {
							Text(isLooking ? "Looking up..." : "Look up")
							if isLooking {
								Spacer()
								ProgressView()
							}
						}
					}
					.disabled(barcode.isEmpty || isLooking)
				}
				
				if let message {
					Section {
						Label(message, systemImage: "exclamationmark.circle")
					}
				}
				
				Section {} footer: {
					Text("Product data from [Open Food Facts](https://world.openfoodfacts.org).")
				}
			}
			.navigationTitle("Add food")
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .cancellationAction) {
					Button("Cancel") {
						dismiss()
					}
				}
			}
			.navigationDestination(item: $product) { product in
				ProductConfirmView(product: product, day: day) {
					dismiss()
				}
			}
			.onAppear {
				isFieldFocused = true
			}
		}
		.presentationDetents([.medium, .large])
		.onDisappear {
			lookup?.cancel()
		}
    }
	
	private func startLookup() {
		message = nil
		lookup = Task {
			await lookUp()
		}
	}
	
	private func lookUp() async {
		let result = await food.lookup(barcode)
		defer { lookup = nil }
		guard !Task.isCancelled else { return }
		
		switch result {
		case .found(let found):
			isFieldFocused = false
			product = found
		case .notFound:
			message = "No product with this barcode on Open Food Facts. Check the numbers and try again."
		case .invalidBarcode:
			message = "Enter the 8 to 14 digits printed under the barcode."
		case .offline:
			message = "No internet connection. Try again when you're back online."
		case .rateLimited(let seconds):
			message = "Too many requests. Try again in \(seconds ?? 60) seconds."
		case .failed:
			message = "Something went wrong. Try again later."
		}
	}
}
