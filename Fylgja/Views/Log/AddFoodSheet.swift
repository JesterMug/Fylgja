//
//  AddFoodSheet.swift
//  Fylgja
//
//  Created by JesterMug on 12/10/2026.
//

import SwiftUI
import VisionKit

/// The screens inside the add-food sheet
enum FoodRoute: Hashable {
	case scan
	case search
	case confirm(FoodProduct)
}

struct AddFoodSheet: View {
	enum Start: Identifiable {
		case scan
		case search
		
		var id: Self { self }
	}
	
	let start: Start
	let day: Date
	
	@Environment(\.dismiss) private var dismiss
	@State private var path: [FoodRoute] = []
	
	/// Where the camera can't scan like simulator and older iphones without support
	static var canScan: Bool {
		DataScannerViewController.isSupported
	}
	
	var body: some View {
		NavigationStack(path: $path) {
			screen(for: start == .search ? .search : .scan)
				.toolbar {
					ToolbarItem(placement: .cancellationAction) {
						Button("Cancel") {
							dismiss()
						}
					}
				}
				.navigationDestination(for: FoodRoute.self) { route in
					screen(for: route)
				}
		}
	}
	
	@ViewBuilder
	private func screen(for route: FoodRoute) -> some View {
		switch route {
		case .scan:
			BarcodeScannerView(onFound: open)
		case .search:
			ProductSearchView(onFound: open)
		case .confirm(let product):
			ProductConfirmView(product: product, day: day) {
				dismiss()
			}
		}
	}
	
	private func open(_ product: FoodProduct) {
		path.append(.confirm(product))
	}
}
