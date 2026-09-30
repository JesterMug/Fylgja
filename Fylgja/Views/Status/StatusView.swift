//
//  StatusView.swift
//  Fylgja
//
//  Created by JesterMug on 29/9/2026.
//

import SwiftUI

struct StatusView: View {
	@Environment(ProgressionStore.self) private var store
	
	var body: some View {
		Text("Level \(store.level) · \(store.totalXP) XP")
			.navigationTitle("Status")
	}
}
