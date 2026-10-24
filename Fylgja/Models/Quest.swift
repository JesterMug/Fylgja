//
//  Quest.swift
//  Fylgja
//
//  Created by JesterMug on 27/9/2026.
//

import Foundation
import SwiftData

enum QuestConditionKind: String, Codable {
	case workout
	case distance
	case steps
	case sleep
	case mindful
	case mealLogged
}

enum QuestState: String, Codable {
	case issued
	case completed
	case missed
}

@Model
final class Quest {
	@Attribute(.unique) var id: UUID
	var issuedFor: Date
	var objective: String
	var targetStatRaw: String
	var conditionKindRaw: String
	var conditionTarget: Double
	var conditionWorkoutType: UInt?
	private(set) var stateRaw: String
	private(set) var completedAt: Date?
	private(set) var closedBySourceID: String?
	var scheduledStart: Date?
	var scheduledEnd: Date?
	var order: Int = 0			// position in the day, the focus quest first
	var reason: String = ""		// why the System issued it
	
	var targetStat: StatKey {
		get { StatKey(rawValue: targetStatRaw) ?? .str }
	}
	
	var conditionKind: QuestConditionKind {
		get { QuestConditionKind(rawValue: conditionKindRaw) ?? .workout }
	}
	
	var state: QuestState {
		get { QuestState(rawValue: stateRaw) ?? .issued }
	}
	
	init(issuedFor: Date, objective: String, targetStat: StatKey, conditionKind: QuestConditionKind, conditionTarget: Double, conditionWorkoutType: UInt? = nil, scheduledStart: Date? = nil, scheduledEnd: Date? = nil) {
		self.id = UUID()
		self.issuedFor = issuedFor
		self.objective = objective
		self.targetStatRaw = targetStat.rawValue
		self.conditionKindRaw = conditionKind.rawValue
		self.conditionTarget = conditionTarget
		self.conditionWorkoutType = conditionWorkoutType
		self.stateRaw = QuestState.issued.rawValue
		self.scheduledStart = scheduledStart
		self.scheduledEnd = scheduledEnd
	}
	
	/// A missed quest can still complete, because Health from a Watch can arrive after the deadline
	func complete(by sourceID: String, at date: Date) -> Bool {
		guard self.state == .issued else { return false }
		self.stateRaw = QuestState.completed.rawValue
		self.completedAt = date
		self.closedBySourceID = sourceID
		return true
	}
	
	func markMissed() -> Bool {
		guard self.state == .issued else { return false }
		self.stateRaw = QuestState.missed.rawValue
		return true
	}
}

extension Quest {
	convenience init(_ pick: QuestGenerator.Pick, order: Int, issuedFor: Date) {
		self.init(issuedFor: issuedFor,
				  objective: pick.template.objective,
				  targetStat: pick.template.condition.stat,
				  conditionKind: pick.template.condition.kind,
				  conditionTarget: pick.template.condition.target,
				  conditionWorkoutType: pick.template.condition.workoutType)
		self.order = order
		self.reason = pick.reason
	}
	
	var condition: QuestCondition {
		QuestCondition(kind: conditionKind, target: conditionTarget, stat: targetStat, workoutType: conditionWorkoutType)
	}
}
