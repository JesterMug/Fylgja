//
//  FylgjaApp.swift
//  Fylgja
//
//  Created by JesterMug on 24/9/2026.
//

import SwiftUI
import SwiftData

@main
struct FylgjaApp: App {
	private let container: ModelContainer
	@State private var store: ProgressionStore
	
	init() {
		do {
			let container = try ModelContainer(for: PlayerProfile.self, Achievement.self, AssessmentResult.self, FoodEntry.self, FoodItem.self, Quest.self, Skill.self, StatState.self, XPEvent.self)
			self.container = container
			_store = State(initialValue: ProgressionStore(context: container.mainContext, health: HealthKitProvider()))
		} catch {
			fatalError("Could not open the database: \(error)")
		}
	}
	
    var body: some Scene {
        WindowGroup {
            RootView()
        }
		.modelContainer(container)
		.environment(store)
    }
}
