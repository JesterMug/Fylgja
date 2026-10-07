//
//  DemoBanner.swift
//  Fylgja
//
//  Created by JesterMug on 5/10/2026.
//

import SwiftUI

struct DemoBanner: View {
	var body: some View {
		Label("Demo data", systemImage: "testtube.2")
			.font(.footnote.weight(.semibold))
			.foregroundStyle(.secondary)
			.frame(maxWidth: .infinity)
			.padding(.vertical, 8)
			.background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 14))
			.accessibilityElement(children: .combine)
			.accessibilityLabel("Demo data is on")
	}
}
