//
//  StatusView.swift
//  Fylgja
//
//  Created by JesterMug on 29/9/2026.
//

import SwiftUI
import SwiftData

struct StatusView: View {
	@Environment(ProgressionStore.self) private var store
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize
	@ScaledMetric(relativeTo: .largeTitle) private var levelSize = 54
	@Query private var profiles: [PlayerProfile]
	@Query(sort: \Quest.issuedFor) private var quests: [Quest]
	@AppStorage(SettingsKey.demoMode) private var demoMode = false
	
	private var rank: Rank? {
		store.vitAvailable ? (profiles.first?.rank ?? .E) : nil
	}
	
	private var todaysQuests: [Quest] {
		quests.filter { Calendar.current.isDateInToday($0.issuedFor) }
	}
	
	var body: some View {
		let progress = LevelCurve.progress(forTotal: store.totalXP)
		
		ScrollView {
			VStack(alignment: .leading, spacing: 20) {
				if demoMode { DemoBanner() }
				if store.lastSyncError != nil {
					Label("Couldn't read Health. Pull down to refresh.", systemImage: "exclamationmark.triangle")
						.font(.subheadline)
						.padding()
						.frame(maxWidth: .infinity, alignment: .leading)
						.background(Color.cardFill, in: .rect(cornerRadius: 16))
				}
				
				levelCard(progress: progress)
				
				if store.hasNoData && !store.isSyncing {
					noDataState
				} else {
					statPanel
					if rank == nil { rankNeedsRecovery }
				}
				
				today
			}
			.padding(.horizontal, 20)
			.padding(.bottom, 20)
			.animation(.default, value: store.totalXP)
		}
		.navigationTitle("Status")
		.toolbarTitleDisplayMode(.inlineLarge)
		.refreshable { await store.sync() }
		.toolbar {
			ToolbarItem(placement: .topBarTrailing) {
				NavigationLink { SettingsView() } label: { Label("Profile", systemImage: "person") }
			}
		}
	}
	
	// MARK: Hero

	@ViewBuilder private func hero(level: Int) -> some View {
		if let rank {
			HStack(alignment: .center, spacing: 16) {
				RankGlyph(rank: rank)
				VStack(alignment: .leading, spacing: 0) {
					levelLabel
					levelNumber(level)
				}
			}
			.accessibilityElement(children: .combine)
		} else {
			VStack(alignment: .leading, spacing: 0) {
				HStack(spacing: 8) {
					levelLabel
					Badge(text: "UNRANKED", size: .large)
				}
				levelNumber(level)
			}
			.accessibilityElement(children: .combine)
		}
	}
	
	@ViewBuilder private func levelCard(progress: LevelProgress) -> some View {
		if rank != nil {
			NavigationLink {
				RankProgressView()
			} label: {
				levelCardContent(progress: progress, showsChevron: true)
			}
			.buttonStyle(.plain)
			.accessibilityHint("Shows what each rank needs")
		} else {
			levelCardContent(progress: progress, showsChevron: false)
		}
	}
	
	private func levelCardContent(progress: LevelProgress, showsChevron: Bool) -> some View {
		VStack(alignment: .leading, spacing: 16) {
			HStack(alignment: .center, spacing: 10) {
				hero(level: progress.level)
				Spacer(minLength: 0)
				if showsChevron {
					Image(systemName: "chevron.right")
						.font(.footnote.weight(.semibold))
						.foregroundStyle(.tertiary)
						.accessibilityHidden(true)
				}
			}
			levelBar(progress)
		}
		.padding(.horizontal, 20)
		.padding(.vertical, 20)
		.background(Color.cardFill, in: .rect(cornerRadius: 24))
		.contentShape(.rect(cornerRadius: 24))
	}

	private var levelLabel: some View {
		Text("Level")
			.font(.caption.monospaced())
			.textCase(.uppercase)
			.tracking(2)
			.foregroundStyle(.secondary)
	}

	private func levelNumber(_ level: Int) -> some View {
		Text("\(level)")
			.font(.system(size: levelSize, weight: .bold))
			.monospacedDigit()
			.contentTransition(.numericText())
	}

	private func levelBar(_ progress: LevelProgress) -> some View {
		VStack(alignment: .leading, spacing: 10) {
			CapsuleBar(fraction: Double(progress.into) / Double(progress.needed), height: 7)
			HStack {
				Text("\(progress.into.formatted()) XP")
				Spacer()
				Text("\(progress.remaining.formatted()) to Level \(progress.level + 1)")
			}
			.font(.subheadline)
			.monospacedDigit()
			.foregroundStyle(.secondary)
		}
		.accessibilityElement(children: .ignore)
		.accessibilityLabel("Level progress")
		.accessibilityValue("\(progress.into) XP. \(progress.remaining) to Level \(progress.level + 1).")
	}
	
	// MARK: Stats
	
	private var statPanel: some View {
		let next = RankEvaluator.nextGate(after: rank)
		return Group {
			if dynamicTypeSize.isAccessibilitySize {
				VStack(spacing: 10) {
					ForEach(StatKey.allCases, id: \.self) { meter(for: $0, nextGate: next) }
				}
			} else {
				Grid(horizontalSpacing: 10, verticalSpacing: 10) {
					GridRow { meter(for: .str, nextGate: next); meter(for: .agi, nextGate: next) }
					GridRow { meter(for: .vit, nextGate: next); meter(for: .will, nextGate: next) }
				}
			}
		}
		.padding(14)
		.background(Color.panelFill, in: .rect(cornerRadius: 24))
		.overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(Color.hairline) }
	}
	
	@ViewBuilder private func meter(for key: StatKey, nextGate: RankEvaluator.Gate?) -> some View {
		let meter = StatMeter(key: key, value: store.stats[key], result: store.statResults[key], ranked: rank != nil, nextGate: nextGate)
		if store.stats[key] != nil {
			NavigationLink {
				LedgerView(key: key)
			} label: {
				meter
			}
			.buttonStyle(.plain)
			.accessibilityHint("Shows what changed it, day by day")
		} else {
			meter
		}
	}
	
	private var rankNeedsRecovery: some View {
		NavigationLink {
			RankProgressView()
		} label: {
			HStack(alignment: .center, spacing: 10) {
				HStack(alignment: .top, spacing: 14) {
					RankGlyph(rank: nil, size: 34)
					VStack(alignment: .leading, spacing: 4) {
						Text("Rank needs your recovery")
							.font(.headline)
						Text("Wear an Apple Watch to bed. Vitality starts from your first recorded night, and your rank follows from everything already here.")
							.font(.subheadline)
							.foregroundStyle(.secondary)
					}
				}
				Spacer(minLength: 0)
				Image(systemName: "chevron.right")
					.font(.footnote.weight(.semibold))
					.foregroundStyle(.tertiary)
			}
			.padding(16)
			.frame(maxWidth: .infinity, alignment: .leading)
			.background(Color.panelFill, in: .rect(cornerRadius: 24))
			.overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(Color.hairline) }
			.accessibilityElement(children: .combine)
		}
		.buttonStyle(.plain)
		.accessibilityHint("Shows what each rank needs")
	}
	
	// MARK: Today
	
	private var today: some View {
		VStack(alignment: .leading, spacing: 10) {
			Text("Today")
				.font(.headline)
				.accessibilityAddTraits(.isHeader)
			if todaysQuests.isEmpty {
				VStack(alignment: .leading, spacing: 2) {
					Text("No quests yet")
						.font(.headline)
					Text("The System issues new quests each morning.")
						.font(.subheadline)
						.foregroundStyle(.secondary)
				}
				.padding(.horizontal, 14)
				.padding(.vertical, 16)
				.frame(maxWidth: .infinity, alignment: .leading)
				.background(Color.cardFill, in: .rect(cornerRadius: 22))
				.accessibilityElement(children: .combine)
			} else {
				ForEach(todaysQuests) { quest in
					QuestRow(title: quest.objective, detail: detail(for: quest),
							 stat: quest.targetStat, progress: quest.state == .completed ? 1 : 0)
				}
			}
		}
	}
	
	private func detail(for quest: Quest) -> String {
		switch quest.state {
		case .completed: return "Done"
		case .missed: return "Missed"
		case .issued:
			switch quest.conditionKind {
			case .workout: return "Closes when Health records the workout"
			case .sleep: return "Closes when Health records tonight's sleep"
			case .mindful: return "Closes when Health records mindful minutes"
			case .mealLogged: return "Closes when you log a meal"
			}
		}
	}
	
	// MARK: No data
	
	@ViewBuilder private var noDataState: some View {
		switch store.healthAccess {
		case .unavailable:
			ContentUnavailableView {
				Label("Health isn't available on this device", systemImage: "heart.slash")
			} description: {
				Text("Fylgja needs the Health app, which this device doesn't have.")
			}
		case .needsRequest:
			ContentUnavailableView {
				Label("Connect Health", systemImage: "heart.text.square")
			} description: {
				Text("Fylgja reads your workouts, steps, heart and fitness data, sleep, mindful minutes and date of birth.")
			} actions: {
				Button("Connect Health") {
					Task { await store.connectHealth() }
				}
				.buttonStyle(.glassProminent)
				.tint(.accentFill)
			}
		case .ready:
			ContentUnavailableView {
				Label("No Health data visible yet", systemImage: "heart.text.square")
			} description: {
				Text("Record a workout or a night's sleep, then come back. To check access, go to Settings → Privacy & Security → Health → Fylgja.")
			}
		}
	}
}
