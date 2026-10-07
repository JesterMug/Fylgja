//
//  SettingsView.swift
//  Fylgja
//
//  Created by JesterMug on 5/10/2026.
//

import SwiftUI

struct SettingsView: View {
	@AppStorage(SettingsKey.demoMode) private var demoMode = false
	
	var body: some View {
		Form {
			Section {
				Toggle("Demo Data", isOn: $demoMode)
			} header: {
				Text("Data")
			} footer: {
				Text("Shows sample activity instead of your Health data. Your own data isn't changed.")
			}
		}
		.navigationTitle("Settings")
	}
}

#Preview {
	NavigationStack {
		SettingsView()
	}
}
