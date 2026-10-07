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
	@ScaledMetric(relativeTo: .largeTitle) private var levelSize = 56
	@Query private var profiles: [PlayerProfile]
	
	private var columns: [GridItem] {
		dynamicTypeSize.isAccessibilitySize
			? [GridItem(.flexible())]
			: [GridItem(.flexible()), GridItem(.flexible())]
	}

	var body: some View {
		let progress = LevelCurve.progress(forTotal: store.totalXP)
		
		ScrollView() {
			VStackLayout(alignment: .leading, spacing: 24) {
				if let error = store.lastSyncError {
					Label("Couldn't read Health: \(error)", systemImage: "exclamationmark.triangle")
						.font(.subheadline)
						.padding()
						.frame(maxWidth: .infinity, alignment: .leading)
						.background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 14))
				}
				
				HStack(alignment: .top, spacing: 16) {
					RankGlyph(rank: profiles.first?.rank ?? .E)
					VStack(alignment: .leading, spacing: 0) {
						Text("Level")
							.font(.caption)
							.monospaced()
							.textCase(.uppercase)
							.foregroundStyle(.secondary)
							.padding(.bottom, -8)
						Text("\(progress.level)")
							.font(.system(size: levelSize, weight: .bold))
							.contentTransition(.numericText())
					}
				}
				.accessibilityElement(children: .combine)
				
				VStack(alignment: .leading) {
					ProgressView(value: Double(progress.into), total: Double(progress.needed))
					HStack {
						Text("\(progress.into.formatted()) XP")
							.font(.subheadline)
							.monospacedDigit()
							.foregroundStyle(.secondary)
						Spacer()
						Text("\(progress.needed.formatted()) to Level \(progress.level + 1)")
							.font(.subheadline)
							.monospacedDigit()
							.foregroundStyle(.secondary)
					}
				}

				if store.totalXP == 0 && !store.isSyncing {
					ContentUnavailableView {
						Label("No Health data yet", systemImage: "heart.text.square")
					} description: {
						Text("Record a workout or a night's sleep, then come back. If you didn't allow access, you can change it in Settings under Privacy & Security, then Health.")
					}
				} else {
					LazyVGrid(columns: columns, spacing: 12) {
						ForEach(StatKey.allCases, id: \.self) { key in
							StatMeter(key: key, value: store.stats[key])
						}
					}
					.background(Color(.systemGroupedBackground), in: .rect(cornerRadius: 14))
				}
				VStack {
					Text("Daily Quests")
						.font(.title3.bold())
				}
			}
			.padding()
			.animation(.default, value: store.totalXP)
		}
		.navigationTitle("Status")
		.refreshable { await store.sync() }
	}
}
