//
//  QuestsTodayView.swift
//  Fylgja
//
//  Created by JesterMug on 29/9/2026.
//

import SwiftUI
import SwiftData

/// Today's quests. Nothing here completes a quest, only Health and the food log do
struct QuestsTodayView: View {
	@Environment(ProgressionStore.self) private var store
	@Query private var quests: [Quest]
	
	init() {
		let calendar = Calendar.current
		let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: .now)) ?? .distantPast
		// from yesterday, so last night's sleep quest stays until the night closes
		_quests = Query(filter: #Predicate<Quest> { $0.issuedFor >= yesterday },
						sort: [SortDescriptor(\.issuedFor), SortDescriptor(\.order)])
	}
	
	private var focus: Quest? {
		quests.first { Calendar.current.isDateInToday($0.issuedFor) && $0.order == 0 }
	}
	
	private var issued: [Quest] {
		quests.filter { $0.state == .issued }
	}
	
	private var closedToday: [Quest] {
		quests
			.filter { quest in quest.state == .completed && (quest.completedAt.map(Calendar.current.isDateInToday) ?? false) }
			.sorted { ($0.completedAt ?? .distantPast) < ($1.completedAt ?? .distantPast) }
	}
	
	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: 20) {
				Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)))
					.font(.subheadline.monospaced())
					.textCase(.uppercase)
					.tracking(2)
					.foregroundStyle(.secondary)
				
				if issued.isEmpty && closedToday.isEmpty {
					ContentUnavailableView {
						Label("No quests yet", systemImage: "target")
					} description: {
						Text("The System issues today's quests when it next reads your Health data. Pull down to check now.")
					}
				} else {
					if let focus, !focus.reason.isEmpty {
						reasonCard(for: focus)
					}
					if store.healthAccess == .unavailable {
						healthUnavailable
					}
					if !issued.isEmpty {
						section("Issued") {
							ForEach(issued) { quest in
								NavigationLink {
									QuestDetailView(quest: quest)
								} label: {
									QuestRow(QuestDisplay(quest: quest, progress: store.questProgress[quest.id]))
								}
								.buttonStyle(.plain)
								.accessibilityHint("Shows what closes it")
							}
						}
					}
					if !closedToday.isEmpty {
						section("Closed today") {
							ForEach(closedToday) { quest in
								NavigationLink {
									QuestDetailView(quest: quest)
								} label: {
									ClosedQuestRow(display: QuestDisplay(quest: quest, progress: store.questProgress[quest.id]))
								}
								.buttonStyle(.plain)
							}
						}
					}
				}
			}
			.padding(.horizontal, 20)
			.padding(.bottom, 20)
			.animation(.default, value: closedToday.map(\.id))
		}
		.navigationTitle("Quests")
		.toolbarTitleDisplayMode(.inlineLarge)
		.refreshable { await store.sync() }
		.sensoryFeedback(.success, trigger: closedToday.count) { old, new in new > old }
		.toolbar {
			ToolbarItem(placement: .topBarTrailing) {
				NavigationLink {
					QuestHistoryView()
				} label: {
					Label("History", systemImage: "clock.arrow.circlepath")
				}
			}
		}
	}
	
	private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
		VStack(alignment: .leading, spacing: 10) {
			Text(title)
				.font(.headline)
				.accessibilityAddTraits(.isHeader)
			content()
		}
	}
	
	private func reasonCard(for quest: Quest) -> some View {
		HStack(alignment: .top, spacing: 14) {
			Image(systemName: quest.targetStat.symbolName)
				.font(.title3)
				.foregroundStyle(.tint)
				.frame(width: 28)
				.accessibilityHidden(true)
			Text(quest.reason)
				.font(.body)
		}
		.padding(16)
		.frame(maxWidth: .infinity, alignment: .leading)
		.background(Color.accentColor.opacity(0.16), in: .rect(cornerRadius: 24))
	}
	
	private var healthUnavailable: some View {
		Label("Health isn't available on this device, so only food quests can close.", systemImage: "heart.slash")
			.font(.subheadline)
			.foregroundStyle(.secondary)
			.padding(16)
			.frame(maxWidth: .infinity, alignment: .leading)
			.background(Color.cardFill, in: .rect(cornerRadius: 22))
	}
}

/// A quest Health or the food log closed today with what closed it
private struct ClosedQuestRow: View {
	let display: QuestDisplay
	
	var body: some View {
		HStack(alignment: .firstTextBaseline, spacing: 12) {
			Image(systemName: "checkmark")
				.font(.body.weight(.semibold))
				.foregroundStyle(Color.positive)
				.accessibilityHidden(true)
			VStack(alignment: .leading, spacing: 4) {
				Text(display.quest.objective)
					.font(.headline)
					.foregroundStyle(.secondary)
				Text(display.closedBy)
					.font(.subheadline)
					.foregroundStyle(.secondary)
			}
			Spacer(minLength: 8)
			if let time = display.closedTime {
				Text(time)
					.font(.subheadline.monospaced())
					.foregroundStyle(.secondary)
			}
		}
		.padding(.horizontal, 14)
		.padding(.vertical, 16)
		.frame(maxWidth: .infinity, alignment: .leading)
		.background(Color.cardFill, in: .rect(cornerRadius: 22))
		.accessibilityElement(children: .ignore)
		.accessibilityLabel("Closed. \(display.quest.objective)")
		.accessibilityValue("\(display.closedBy). \(display.closedTime ?? "")")
	}
}
