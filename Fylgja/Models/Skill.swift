//
//  Skill.swift
//  Fylgja
//
//  Created by JesterMug on 27/9/2026.
//

import Foundation
import SwiftData

@Model
final class Skill {
	@Attribute(.unique) var workoutType: UInt
	var firstRecordedDate: Date
	@Relationship(deleteRule: .cascade, inverse: \Achievement.skill)
	var achievements: [Achievement] = []
	
	init(workoutType: UInt, firstRecordedDate: Date) {
		self.workoutType = workoutType
		self.firstRecordedDate = firstRecordedDate
	}
}
