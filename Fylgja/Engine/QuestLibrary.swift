//
//  QuestLibrary.swift
//  Fylgja
//
//  Created by JesterMug on 20/10/2026.
//

import HealthKit

struct QuestCondition: Equatable {
	let kind: QuestConditionKind
	let target: Double				// either minutes, or meals for a food quest
	let stat: StatKey
	var workoutType: UInt? = nil
}

struct QuestTemplate: Equatable {
	let objective: String
	let condition: QuestCondition
}

extension QuestConditionKind {
	/// The daily pillar a quest of this kind counts towards
	var pillar: String {
		switch self {
		case .workout, .distance, .steps:
			"training"
		case .sleep, .mindful:
			"recovery"
		case .mealLogged:
			"food"
		}
	}
}

enum QuestLibrary {
	static let sleep = QuestTemplate(objective: "Sleep 7 hours tonight",
									 condition: QuestCondition(kind: .sleep, target: 420, stat: .vit))
	
	static let oneFood = QuestTemplate(objective: "Log a meal",
									   condition: QuestCondition(kind: .mealLogged, target: 1, stat: .will))
	
	static let threeFoods = QuestTemplate(objective: "Log three foods today",
										  condition: QuestCondition(kind: .mealLogged, target: 3, stat: .will))
	
	/// The training quest on a recovery day
	static let easyWalk = QuestTemplate(objective: "Walk for 20 minutes", condition: QuestCondition(kind: .workout, target: 20, stat: .agi, workoutType: HKWorkoutActivityType.walking.rawValue))
	
	/// Activities whose sessions Health records with a distance
	static let distanceTypes: Set<UInt> = [
		HKWorkoutActivityType.running.rawValue,
		HKWorkoutActivityType.walking.rawValue,
		HKWorkoutActivityType.hiking.rawValue,
		HKWorkoutActivityType.cycling.rawValue,
		HKWorkoutActivityType.swimming.rawValue,
		HKWorkoutActivityType.rowing.rawValue,
	]
	
	/// A session for STR or AGI. Any activity that trains the stat counts, so the user chooses what to do
	static func training(_ stat: StatKey, minutes: Int) -> QuestTemplate {
		let activity = stat == .str ? "Strength train" : "Cardio"
		return QuestTemplate(objective: "\(activity) for \(minutes) minutes",
							 condition: QuestCondition(kind: .workout, target: Double(minutes), stat: stat))
	}
	
	/// A session of one activity, like "Run for 30 minutes"
	static func activity(_ workoutType: UInt, minutes: Int) -> QuestTemplate {
		QuestTemplate(objective: "\(WorkoutCategory.name(for: workoutType)) for \(minutes) minutes",
					  condition: QuestCondition(kind: .workout, target: Double(minutes), stat: WorkoutCategory.stat(for: workoutType), workoutType: workoutType))
	}
	
	/// One session of an activity covering a distance, like "Run 5 km"
	static func distance(_ workoutType: UInt, metres: Double) -> QuestTemplate {
		let kilometres = (metres / 1000).formatted(.number.precision(.fractionLength(0...1)))
		return QuestTemplate(objective: "\(WorkoutCategory.name(for: workoutType)) \(kilometres) km",
							 condition: QuestCondition(kind: .distance, target: metres, stat: WorkoutCategory.stat(for: workoutType), workoutType: workoutType))
	}
	
	static func steps(_ count: Int) -> QuestTemplate {
		QuestTemplate(objective: "Walk \(count.formatted()) steps",
					  condition: QuestCondition(kind: .steps, target: Double(count), stat: .agi))
	}
	
	static func mindful(minutes: Int) -> QuestTemplate {
		QuestTemplate(objective: "\(minutes) mindful minutes",
					  condition: QuestCondition(kind: .mindful, target: Double(minutes), stat: .vit))
	}
	
	/// Why a quest was issued when it isn't the day's focus
	static func pillarReason(for condition: QuestCondition) -> String {
		switch condition.kind {
		case .workout, .distance:
			"Training on most days keeps \(condition.stat.title) from fading."
		case .steps:
			"Steps count toward Agility, so a day on foot still keeps it moving."
		case .sleep:
			"A full night is the biggest part of Vitality, and it meets the recovery pillar."
		case .mindful:
			"Mindful minutes add to Vitality and meet the recovery pillar."
		case .mealLogged:
			"Logged food meets the food pillar, and days that meet two pillars build Willpower."
		}
	}
}
