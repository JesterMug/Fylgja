//
//  ProductSearchModel.swift
//  Fylgja
//
//  Created by JesterMug on 12/10/2026.
//

import Foundation
import Observation

@Observable
final class ProductSearchModel {
	enum Phase: Equatable {
		case idle
		case searching
		case results
		case offline
		case rateLimited(until: Date)
		case failed
	}
	
	var query = ""
	private(set) var phase = Phase.idle
	private(set) var searchedFor = ""
	private(set) var results: [ProductSearchResult] = []
	private(set) var openProblem: LookupProblem?
	@ObservationIgnored private var searchTask: Task<Void, Never>?
	
	/// Returns the search it started, or nil when there's nothing to search or the rate limit still applies
	@discardableResult
	func submit(using food: FoodLogStore, now: Date = .now) -> Task<Void, Never>? {
		let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
		guard !text.isEmpty else { return nil }
		if case .rateLimited(let until) = phase, until > now { return nil }
		
		searchTask?.cancel()
		searchedFor = text
		openProblem = nil
		let saved = food.cachedFoods(matching: text).map { ProductSearchResult(product: $0) }
		results = saved
		phase = .searching
		
		let task = Task {
			let outcome = await food.search(text)
			guard !Task.isCancelled else { return }
			
			switch outcome {
			case .results(let found):
				let savedCodes = Set(saved.map(\.barcode))
				results = saved + found.filter { !savedCodes.contains($0.barcode) }
				phase = .results
			case .offline:
				phase = .offline
			case .rateLimited(let seconds):
				phase = .rateLimited(until: OpenFoodFactsClient.retryDate(after: seconds))
			case .failed:
				phase = .failed
			}
		}
		searchTask = task
		return task
	}
	
	/// Looks the chosen product up in full, from the phone when it's saved, so Confirm has its serving and every value
	func open(_ result: ProductSearchResult, using food: FoodLogStore) async -> FoodProduct? {
		openProblem = nil
		let lookup = await food.lookup(result.barcode)
		if case .found(let product) = lookup {
			return product
		}
		openProblem = LookupProblem(lookup)
		return nil
	}
}
