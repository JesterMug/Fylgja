//
//  DayLogView.swift
//  Fylgja
//
//  Created by JesterMug on 29/9/2026.
//

import Foundation
import SwiftUI

struct DayLogView: View {
	var body: some View {
		ContentUnavailableView {
			Label("Nothing logged today", systemImage: "tray.fill")
		} description: {
			Text("Scan a barcode to log what you eat.")
		}
		.navigationTitle(Text("Log"))
		.toolbarTitleDisplayMode(.inlineLarge)
	}
}
