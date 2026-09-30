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
	private let health: any HealthDataProviding = HealthKitProvider()
	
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
				ColdOpenView(health: health)
			}
		}
	}
}

#Preview {
	RootView()
		.modelContainer(for: [PlayerProfile.self, Achievement.self, AssessmentResult.self, FoodEntry.self, FoodItem.self, Quest.self, Skill.self, StatState.self, XPEvent.self], inMemory: true)
}
