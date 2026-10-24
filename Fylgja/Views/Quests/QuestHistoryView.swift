//
//  QuestHistoryView.swift
//  Fylgja
//
//  Created by JesterMug on 23/10/2026.
//

import SwiftUI
import SwiftData

/// Every past and current quest by week
struct QuestHistoryView: View {
	@Query(sort: \Quest.issuedFor, order: .reverse) private var quests: [Quest]
	
	var body: some View {
		let groups = QuestHistory.groups(for: quests)
		
		Group {
			if groups.isEmpty {
				ContentUnavailableView {
					Label("No quests yet", systemImage: "clock.arrow.circlepath")
				} description: {
					Text("Every quest the System issues appears here, closed or missed.")
				}
			} else {
				List {
					ForEach(groups) { group in
						Section {
							ForEach(group.quests) { quest in
								NavigationLink {
									QuestDetailView(quest: quest)
								} label: {
									HistoryRow(quest: quest)
								}
								.listRowBackground(Color.cardFill)
							}
						} header: {
							HStack(alignment: .firstTextBaseline) {
								Text(group.title)
									.font(.headline)
									.foregroundStyle(.primary)
								Spacer()
								Text("\(group.closed) of \(group.quests.count) closed")
									.font(.caption.monospaced())
									.textCase(.uppercase)
									.foregroundStyle(.secondary)
							}
							.textCase(nil)
						}
					}
				}
			}
		}
		.navigationTitle("History")
		.toolbarTitleDisplayMode(.large)
	}
}

private struct HistoryRow: View {
	let quest: Quest
	
	private var symbol: (name: String, style: AnyShapeStyle) {
		switch quest.state {
		case .completed:
			("checkmark", AnyShapeStyle(Color.positive))
		case .issued:
			("circle", AnyShapeStyle(.tint))
		case .missed:
			("minus", AnyShapeStyle(.secondary))
		}
	}
	
	/// The time it closed today, Open, or the day it belonged to
	private var trailing: String {
		if quest.state == .issued {
			return "Open"
		}
		if Calendar.current.isDateInToday(quest.issuedFor), let closed = quest.completedAt {
			return closed.formatted(date: .omitted, time: .shortened)
		}
		return quest.issuedFor.formatted(.dateTime.weekday(.abbreviated))
	}
	
	private var spokenState: String {
		switch quest.state {
		case .completed:
			"Closed"
		case .issued:
			"Open"
		case .missed:
			"Missed"
		}
	}
	
	var body: some View {
		HStack(spacing: 12) {
			Image(systemName: symbol.name)
				.font(.subheadline.weight(.semibold))
				.foregroundStyle(symbol.style)
				.frame(width: 20)
				.accessibilityHidden(true)
			Text(quest.objective)
				.foregroundStyle(quest.state == .missed ? .secondary : .primary)
			Spacer(minLength: 8)
			Badge(text: quest.targetStat.rawValue.uppercased(), style: .accent)
			Text(trailing)
				.font(.subheadline.monospaced())
				.foregroundStyle(.secondary)
		}
		.padding(.vertical, 4)
		.accessibilityElement(children: .ignore)
		.accessibilityLabel(quest.objective)
		.accessibilityValue("\(spokenState). \(quest.targetStat.title). \(trailing)")
	}
}
