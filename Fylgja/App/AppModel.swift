//
//  AppModel.swift
//  Fylgja
//
//  Created by JesterMug on 5/10/2026.
//

import Foundation
import SwiftData

enum SettingsKey {
	static let demoMode = "demoMode"
}

final class AppModel {
	static let models: [any PersistentModel.Type] = [
		PlayerProfile.self, Achievement.self, AssessmentResult.self, DailySignal.self, FoodEntry.self,
		FoodItem.self, Quest.self, SessionSignal.self, Skill.self, StatState.self, XPEvent.self,
	]
	
	let realContainer: ModelContainer
	let realStore: ProgressionStore
	let realFood: FoodLogStore
	let demoContainer: ModelContainer
	let demoStore: ProgressionStore
	let demoFood: FoodLogStore
	
	init() throws {
		realContainer = try ModelContainer(for: Schema(Self.models))
		realStore = ProgressionStore(context: realContainer.mainContext, health: HealthKitProvider())
		realFood = FoodLogStore(context: realContainer.mainContext, progression: realStore)
		
		let demo = try Self.makeDemo()
		demoContainer = demo.container
		demoStore = demo.store
		demoFood = demo.food
	}
	
	static func makeDemo(seed: UInt64 = 3178) throws -> (container: ModelContainer, store: ProgressionStore, food: FoodLogStore) {
		let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
		let container = try ModelContainer(for: Schema(models), configurations: configuration)
		
		try PlayerSetup.createIfNeeded(in: container.mainContext)
		let store = ProgressionStore(context: container.mainContext, health: DemoHealthProvider(seed: seed))
		let food = FoodLogStore(context: container.mainContext, progression: store)
		return (container, store, food)
	}
}
