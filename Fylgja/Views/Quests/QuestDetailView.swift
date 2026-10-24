//
//  QuestDetailView.swift
//  Fylgja
//
//  Created by JesterMug on 22/10/2026.
//

import SwiftUI

/// What closes a quest, how far it has got and why it was issued.
struct QuestDetailView: View {
	let quest: Quest
	
	@Environment(ProgressionStore.self) private var store
	@ScaledMetric(relativeTo: .largeTitle) private var ringSize = 180
	@ScaledMetric(relativeTo: .largeTitle) private var valueSize = 48
	
	var body: some View {
		let display = QuestDisplay(quest: quest, progress: store.questProgress[quest.id])
		
		ScrollView {
			VStack(spacing: 20) {
				header(display)
				recordedCard(display)
				if !quest.reason.isEmpty {
					whyCard
				}
				factsCard(display)
			}
			.padding(.horizontal, 20)
			.padding(.bottom, 20)
		}
		.navigationTitle("Quest")
		.toolbarTitleDisplayMode(.inline)
	}
	
	private func header(_ display: QuestDisplay) -> some View {
		VStack(spacing: 14) {
			ProgressRing(fraction: display.fraction) {
				VStack(spacing: 2) {
					Text(display.ringValue)
						.font(.system(size: valueSize, weight: .bold))
						.monospacedDigit()
						.contentTransition(.numericText())
					Text(display.ringCaption)
						.font(.caption.monospaced())
						.textCase(.uppercase)
						.tracking(2)
						.foregroundStyle(.secondary)
				}
			}
			.frame(width: ringSize, height: ringSize)
			.accessibilityElement(children: .ignore)
			.accessibilityLabel("Progress")
			.accessibilityValue(display.spokenProgress)
			
			Text(quest.objective)
				.font(.title2.bold())
				.multilineTextAlignment(.center)
				.accessibilityAddTraits(.isHeader)
			
			HStack(spacing: 8) {
				Badge(text: quest.targetStat.rawValue.uppercased(), style: .accent)
				Badge(text: display.statusChip.uppercased(), style: quest.state == .completed ? .positive : .neutral)
			}
		}
		.padding(.top, 8)
	}
	
	private func recordedCard(_ display: QuestDisplay) -> some View {
		HStack(alignment: .firstTextBaseline, spacing: 12) {
			VStack(alignment: .leading, spacing: 4) {
				Text(display.recordedTitle)
					.font(.headline)
				Text(display.recordedNote)
					.font(.subheadline)
					.foregroundStyle(.secondary)
			}
			Spacer(minLength: 8)
			Text(display.remaining)
				.font(.subheadline.monospaced())
		}
		.padding(16)
		.frame(maxWidth: .infinity, alignment: .leading)
		.background(Color.cardFill, in: .rect(cornerRadius: 22))
		.accessibilityElement(children: .combine)
	}
	
	private var whyCard: some View {
		HStack(alignment: .top, spacing: 14) {
			Image(systemName: "info.circle")
				.font(.title3)
				.foregroundStyle(.tint)
				.accessibilityHidden(true)
			VStack(alignment: .leading, spacing: 4) {
				Text("Why this quest")
					.font(.headline)
					.foregroundStyle(.tint)
				Text(quest.reason)
			}
		}
		.padding(16)
		.frame(maxWidth: .infinity, alignment: .leading)
		.background(Color.accentColor.opacity(0.16), in: .rect(cornerRadius: 22))
		.accessibilityElement(children: .combine)
	}
	
	private func factsCard(_ display: QuestDisplay) -> some View {
		VStack(spacing: 0) {
			fact("Closes when", display.closesWhen)
			Divider()
			fact("Counts toward", display.countsToward)
			Divider()
			fact("Reward", "The activity's own XP")
		}
		.padding(.horizontal, 16)
		.background(Color.cardFill, in: .rect(cornerRadius: 22))
	}
	
	private func fact(_ label: String, _ value: String) -> some View {
		ViewThatFits(in: .horizontal) {
			HStack(alignment: .firstTextBaseline, spacing: 12) {
				Text(label)
					.foregroundStyle(.secondary)
				Spacer(minLength: 8)
				Text(value)
					.multilineTextAlignment(.trailing)
			}
			VStack(alignment: .leading, spacing: 4) {
				Text(label)
					.foregroundStyle(.secondary)
				Text(value)
			}
		}
		.font(.subheadline)
		.padding(.vertical, 14)
		.frame(maxWidth: .infinity, alignment: .leading)
		.accessibilityElement(children: .combine)
	}

}
