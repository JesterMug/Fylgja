//
//  ColdOpenView.swift
//  Fylgja
//
//  Created by JesterMug on 29/9/2026.
//

import SwiftUI
import SwiftData

struct ColdOpenView: View {
	@Environment(\.modelContext) private var context
	@ScaledMetric private var glyphSize = 48
	
	var body: some View {
		VStack {
			Spacer()
			VStack(spacing: 12) {
				Image(systemName: "chevron.backward.chevron.backward.dotted")
					.font(.system(size: glyphSize))
					.rotationEffect(Angle(degrees: 90))
					.symbolEffect(.bounce.up.byLayer, options: .nonRepeating)
					.foregroundStyle(Color.accentColor)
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
			Button { begin() } label: {
				Text("Begin").frame(maxWidth: .infinity)
			}
			.buttonStyle(.glassProminent)
			.tint(.accentFill)
			.controlSize(.large)
			.padding()
		}
	}
	
	func begin() {
		do {
			try PlayerSetup.createIfNeeded(in: context)
		} catch {
			print(error)
		}
	}
}

#Preview {
	ColdOpenView()
}
