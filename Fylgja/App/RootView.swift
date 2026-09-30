//
//  RootView.swift
//  Fylgja
//
//  Created by JesterMug on 27/9/2026.
//

import SwiftUI
import SwiftData

struct RootView: View {
	@Query private var profiles: [PlayerProfile]
	@Environment(ProgressionStore.self) private var store
	@Environment(\.scenePhase) private var scenePhase
	
	var body: some View {
		TabView {
			Tab("Status", systemImage: "gauge.with.needle") {
				NavigationStack {
					StatusView()
				}
			}
			Tab("Quests", systemImage: "target") {
				NavigationStack {
					QuestsTodayView()
				}
			}
			Tab("Skills", systemImage: "square.2.layers.3d") {
				NavigationStack {
					SkillsView()
				}
			}
			Tab("Log", systemImage: "fork.knife") {
				NavigationStack {
					DayLogView()
				}
			}
		}
		.fullScreenCover(isPresented: Binding(get: {profiles.isEmpty}, set: { _ in })) {
			NavigationStack {
				ColdOpenView()
			}
		}
		.onChange(of: scenePhase, initial: true) { _, phase in
			if phase == .active {
				Task {
					await store.sync()
				}
			}
		}
	}
}

#Preview {
	RootView()
		.modelContainer(for: [PlayerProfile.self, Achievement.self, AssessmentResult.self, FoodEntry.self, FoodItem.self, Quest.self, Skill.self, StatState.self, XPEvent.self], inMemory: true)
}
