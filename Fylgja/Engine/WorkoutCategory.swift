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
		HKWorkoutActivityType.coreTraining.rawValue,
		HKWorkoutActivityType.climbing.rawValue,
	]
	
	static let mixedTypes: Set<UInt> = [
		HKWorkoutActivityType.highIntensityIntervalTraining.rawValue,
		HKWorkoutActivityType.crossTraining.rawValue,
	]
	
	/// How a session's stimulus is shared between STR and AGI. Every other activity is AGI
	static func shares(for workoutType: UInt?) -> [StatKey: Double] {
		guard let workoutType else { return [.agi: 1] }
		if strengthTypes.contains(workoutType) { return [.str: 1] }
		if mixedTypes.contains(workoutType) { return [.str: 0.5, .agi: 0.5] }
		return [.agi: 1]
	}
	
	/// The stat a ledger row is filed under
	static func stat(for workoutType: UInt?) -> StatKey {
		shares(for: workoutType)[.str] == nil ? .agi : .str
	}
	
	static func name(for workoutType: UInt?) -> String {
		guard let workoutType, let type = HKWorkoutActivityType(rawValue: workoutType) else { return "Workout" }
		
		switch type {
		case .traditionalStrengthTraining:
			return "Strength training"
		case .functionalStrengthTraining:
			return "Functional strength"
		case .coreTraining:
			return "Core training"
		case .climbing:
			return "Climbing"
		case .highIntensityIntervalTraining:
			return "HIIT"
		case .crossTraining:
			return "Cross-training"
		case .running:
			return "Run"
		case .walking:
			return "Walk"
		case .hiking:
			return "Hike"
		case .cycling:
			return "Ride"
		case .swimming:
			return "Swim"
		case .rowing:
			return "Row"
		case .elliptical:
			return "Elliptical"
		case .stairClimbing, .stairs:
			return "Stairs"
		case .cardioDance, .socialDance:
			return "Dance"
		default:
			return "Workout"
		}
	}
}
