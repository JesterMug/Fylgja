//
//  WorkoutCategory.swift
//  Fylgja
//
//  Created by JesterMug on 30/9/2026.
//

import HealthKit

enum WorkoutCategory {
	static let strengthTypes: Set<UInt> = [
		HKWorkoutActivityType.traditionalStrengthTraining.rawValue,
		HKWorkoutActivityType.functionalStrengthTraining.rawValue,
		HKWorkoutActivityType.coreTraining.rawValue
	]
	
	static func stat(for workoutType: UInt?) -> StatKey {
		guard let workoutType, strengthTypes.contains(workoutType) else {
			return .agi
		}
		return .str
	}
}
