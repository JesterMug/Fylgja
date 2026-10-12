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
	@AppStorage(SettingsKey.demoMode) private var demoMode = false
	private let app: AppModel
	
	init() {
		do {
			app = try AppModel()
		} catch {
			fatalError("Could not open the database: \(error)")
		}
	}
	
    var body: some Scene {
        WindowGroup {
            RootView()
				.id(demoMode)
				.modelContainer(demoMode ? app.demoContainer : app.realContainer)
				.environment(demoMode ? app.demoStore : app.realStore)
				.environment(demoMode ? app.demoFood : app.realFood)
        }
    }
}
