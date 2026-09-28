//
//  AssessmentResult.swift
//  Fylgja
//
//  Created by JesterMug on 27/9/2026.
//

import Foundation
import SwiftData

enum AssessmentTest: String, Codable, CaseIterable {
	case pushUps60s
	case plankHold
	
	var title: String {
		switch self {
		case .pushUps60s: "Push-ups in 60s"
		case .plankHold: "Plank Hold"
		}
	}
}

@Model
final class AssessmentResult {
	@Attribute(.unique) var id: UUID
	var testRaw: String
	var value: Double
	var date: Date
	
	var test: AssessmentTest {
		get { AssessmentTest(rawValue: testRaw) ?? .pushUps60s }
		set { testRaw = newValue.rawValue }
	}
	
	init(test: AssessmentTest, value: Double, date: Date = .now) {
		self.id = UUID()
		self.testRaw = test.rawValue
		self.value = value
		self.date = date
	}
}
