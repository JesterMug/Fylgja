//
//  StatusView.swift
//  Fylgja
//
//  Created by JesterMug on 29/9/2026.
//

import Foundation
import SwiftUI

struct StatusView: View {
	@State private var anchors: [String : Data] = [:]
	
	var body: some View {
		Button("Read Health") {
			Task {
				do {
					let provider = HealthKitProvider()
					try await provider.requestAuthorization()
					let update = try await provider.newSamples(since: anchors)
					anchors = update.anchors
					print("New samples: ", update.samples.count)
				} catch {
					print("Error: ", error)
				}
			}
		}
	}
}
