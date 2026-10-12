//
//  SettingsView.swift
//  Fylgja
//
//  Created by JesterMug on 5/10/2026.
//

import SwiftUI

struct SettingsView: View {
	@AppStorage(SettingsKey.demoMode) private var demoMode = false
	@Environment(ProgressionStore.self) private var store
	
	var body: some View {
		Form {
			Section {
				Toggle("Demo Data", isOn: $demoMode)
			} header: {
				Text("Data")
			} footer: {
				Text("Shows sample activity instead of your Health data.")
			}
			
			Section {
				Button {
					Task { await store.sync(fromStart: true) }
				} label: {
					HStack {
						Text("Resync All Health Data")
						if store.isSyncing {
							Spacer()
							ProgressView()
						}
					}
				}
				.disabled(store.isSyncing || demoMode)
			} header: {
				Text("Health")
			} footer: {
				Text("After you change Fylgja's access to Health, resync to bring in everything you allowed. XP you've already earned stays.")
			}
		}
		.navigationTitle("Settings")
	}
}
