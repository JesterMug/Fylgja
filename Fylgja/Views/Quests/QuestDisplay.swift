//
//  QuestDisplay.swift
//  Fylgja
//
//  Created by JesterMug on 22/10/2026.
//

import Foundation

/// The words and numbers the quest screens show, worked out from a quest and its progress
struct QuestDisplay {
	let quest: Quest
	var progress: QuestProgress? = nil
	var now: Date = .now
	var calendar: Calendar = .current
	
	private var kind: QuestConditionKind {
		quest.conditionKind
	}
	
	private var target: Double {
		quest.conditionTarget
	}
	
	/// A closed quest counts as full even when its evidence is older than the progress window
	private var recorded: Double {
		let amount = progress?.recorded ?? 0
		return quest.state == .completed ? max(amount, target) : amount
	}
	
	var fraction: Double {
		target > 0 ? min(recorded / target, 1) : 0
	}
	
	// MARK: Rows
	
	/// The line under the objective
	var detail: String {
		switch quest.state {
		case .completed:
			closedBy
		case .missed:
			recorded > 0 ? "Missed at \(progressText)" : "Missed"
		case .issued:
			recorded > 0 ? "\(progressText) recorded" : closingSentence
		}
	}
	
	var closedBy: String {
		let source = kind == .mealLogged ? "Logged" : "Closed by Health"
		guard let note = progress?.note else { return source }
		return "\(source) · \(note)"
	}
	
	var closingSentence: String {
		switch kind {
		case .workout:
			"Closes when Health records a \(activity) session of \(Int(target)) minutes or more"
		case .distance:
			"Closes when Health records a \(activity) of \(QuestCloser.kilometres(target)) km or more"
		case .steps:
			"Closes when Health counts \(Int(target).formatted()) steps today"
		case .sleep:
			"Closes when Health records tonight's sleep"
		case .mindful:
			"Closes when Health records \(Int(target)) mindful minutes"
		case .mealLogged:
			target == 1 ? "Closes when you log food today" : "Closes when you log \(Int(target)) foods today"
		}
	}
	
	/// When the quest closed, for rows that show a time
	var closedTime: String? {
		quest.completedAt?.formatted(date: .omitted, time: .shortened)
	}
	
	// MARK: Detail
	
	var ringValue: String {
		kind == .sleep ? (recorded / 60).formatted(.number.precision(.fractionLength(1))) : number(recorded)
	}
	
	var ringCaption: String {
		"of \(amount(target))"
	}
	
	/// The ring read as one phrase for VoiceOver
	var spokenProgress: String {
		progressText
	}
	
	/// The chip beside the stat: when it ends, or how it ended
	var statusChip: String {
		switch quest.state {
		case .completed:
			"Closed \(closedTime ?? "")"
		case .missed:
			"Missed"
		case .issued:
			"Ends \(endText)"
		}
	}
	
	var recordedTitle: String {
		quest.state == .completed ? "Closed by" : "Recorded so far"
	}
	
	var recordedNote: String {
		progress?.note ?? (quest.state == .completed ? "Recorded" : "Nothing recorded yet")
	}
	
	var remaining: String {
		switch quest.state {
		case .completed:
			return "Done"
		case .missed:
			return "Missed"
		case .issued:
			let left = max(target - recorded, 0)
			switch kind {
			case .workout, .mindful:
				return "\(Int(left.rounded(.up))) min to go"
			case .distance:
				return "\(QuestCloser.kilometres(left)) km to go"
			case .steps:
				return "\(Int(left.rounded(.up)).formatted()) steps to go"
			case .sleep:
				return "\(hours(left)) to go"
			case .mealLogged:
				return left == 1 ? "Log one more food" : "Log \(Int(left)) more foods"
			}
		}
	}
	
	var closesWhen: String {
		switch kind {
		case .workout:
			"A \(Int(target)) min \(activity) session"
		case .distance:
			"One \(activity) of \(QuestCloser.kilometres(target)) km or more"
		case .steps:
			"\(Int(target).formatted()) steps today"
		case .sleep:
			"\(hours(target)) asleep tonight"
		case .mindful:
			"\(Int(target)) mindful minutes today"
		case .mealLogged:
			target == 1 ? "One food logged today" : "\(Int(target)) foods logged today"
		}
	}
	
	var countsToward: String {
		"\(quest.targetStat.title) · \(kind.pillar) pillar"
	}
	
	// MARK: Formatting
	
	private var progressText: String {
		kind == .sleep ? "\(amount(recorded)) of \(amount(target))" : "\(number(recorded)) of \(amount(target))"
	}
	
	/// The activity in words: its name when the quest names one, otherwise strength or cardio
	private var activity: String {
		if let type = quest.conditionWorkoutType {
			let name = WorkoutCategory.name(for: type)
			return name == name.uppercased() ? name : name.lowercased()
		}
		return quest.targetStat == .str ? "strength" : "cardio"
	}
	
	/// The deadline shown a minute early, so midnight reads as 23:59 of the quest's own day
	private var endText: String {
		guard let deadline = QuestCloser.deadline(for: kind, issuedFor: quest.issuedFor, calendar: calendar) else { return "" }
		let shown = deadline.addingTimeInterval(-60)
		let time = shown.formatted(date: .omitted, time: .shortened)
		return calendar.isDate(shown, inSameDayAs: now) ? time : "\(shown.formatted(.dateTime.weekday(.abbreviated))) \(time)"
	}
	
	/// A value without its unit
	private func number(_ value: Double) -> String {
		switch kind {
		case .distance:
			QuestCloser.kilometres(value)
		case .steps:
			Int(value).formatted()
		case .workout, .mindful, .sleep, .mealLogged:
			"\(Int(value.rounded(.down)))"
		}
	}
	
	/// A value with its unit
	private func amount(_ value: Double) -> String {
		switch kind {
		case .workout, .mindful:
			"\(Int(value.rounded(.down))) min"
		case .distance:
			"\(QuestCloser.kilometres(value)) km"
		case .steps:
			"\(Int(value).formatted()) steps"
		case .sleep:
			hours(value)
		case .mealLogged:
			Int(value) == 1 ? "1 food" : "\(Int(value)) foods"
		}
	}
	
	private func hours(_ minutes: Double) -> String {
		let whole = Int(minutes.rounded())
		if whole < 60 {
			return "\(whole) min"
		}
		return whole % 60 == 0 ? "\(whole / 60) h" : SignalBuilder.duration(minutes)
	}
}

extension StatKey {
	/// The symbol beside a reason that leans on this stat
	var symbolName: String {
		switch self {
		case .str:
			"dumbbell"
		case .agi:
			"figure.run"
		case .vit:
			"moon.stars"
		case .will:
			"fork.knife"
		}
	}
}
