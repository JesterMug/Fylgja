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
    var body: some Scene {
        WindowGroup {
            RootView()
        }
		.modelContainer(for: [PlayerProfile.self, Achievement.self, AssessmentResult.self, FoodEntry.self, FoodItem.self, Quest.self, Skill.self, StatState.self, XPEvent.self])
    }
}
