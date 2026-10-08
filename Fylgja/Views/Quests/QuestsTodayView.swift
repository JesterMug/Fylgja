//
//  QuestsTodayView.swift
//  Fylgja
//
//  Created by JesterMug on 29/9/2026.
//

import Foundation
import SwiftUI

struct QuestsTodayView: View {
	var body: some View {
		ContentUnavailableView {
			Label("No quests yet", systemImage: "tray.fill")
		} description: {
			Text("The System issues new quests each morning.")
		}
		.navigationTitle(Text("Quests"))
		.toolbarTitleDisplayMode(.inlineLarge)
	}
}
