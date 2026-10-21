//
//  ColdOpenView.swift
//  Fylgja
//
//  Created by JesterMug on 29/9/2026.
//

import SwiftUI

struct ColdOpenView: View {
	@ScaledMetric private var glyphSize = 160
	
	var body: some View {
		VStack {
			Spacer()
			VStack(spacing: 12) {
				Image("Logo")
					.resizable()
					.scaledToFit()
					.frame(width: glyphSize, height: glyphSize)
					.accessibilityHidden(true)
												
				Text("FYLGJA")
					.font(.largeTitle)
					.fontDesign(.monospaced)
					.tracking(8)
					.bold()
					.accessibilityAddTraits(.isHeader)
					.accessibilityLabel("Fylgja")
				
				Text("Most of what you have already done was never counted. That changes now.")
					.font(.body)
					.foregroundStyle(.secondary)
					.multilineTextAlignment(.center)

			}
			.padding(.horizontal)
			Spacer()
		}
		.safeAreaInset(edge: .bottom) {
			NavigationLink {
				HealthAccessView()
			} label: {
				Text("Begin").frame(maxWidth: .infinity)
			}
			.buttonStyle(.glassProminent)
			.tint(.accentFill)
			.controlSize(.large)
			.padding()
		}
	}
}
