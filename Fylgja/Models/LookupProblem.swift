//
//  LookupProblem.swift
//  Fylgja
//
//  Created by JesterMug on 12/10/2026.
//

import Foundation

/// Why a barcode lookup ended without a product
enum LookupProblem: Equatable {
	case notFound
	case offline
	case rateLimited(until: Date)
	case failed
	
	init?(_ lookup: FoodLookup, now: Date = .now) {
		switch lookup {
		case .found:
			return nil
		case .invalidBarcode, .notFound:
			self = .notFound
		case .offline:
			self = .offline
		case .rateLimited(let seconds):
			self = .rateLimited(until: OpenFoodFactsClient.retryDate(after: seconds, from: now))
		case .failed:
			self = .failed
		}
	}
	
	var retryDate: Date? {
		if case .rateLimited(let until) = self { until } else { nil }
	}
}
