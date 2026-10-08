//
//  SkillsView.swift
//  Fylgja
//
//  Created by JesterMug on 29/9/2026.
//

import Foundation
import SwiftUI

struct SkillsView: View {
	var body: some View {
		ContentUnavailableView {
			Label("No skills yet", systemImage: "tray.fill")
		} description: {
			Text("Record a workout and its type becomes a skill.")
		}
		.navigationTitle(Text("Skills"))
		.toolbarTitleDisplayMode(.inlineLarge)
	}
}
