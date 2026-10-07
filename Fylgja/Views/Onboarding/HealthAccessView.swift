//
//  HealthAccessView.swift
//  Fylgja
//
//  Created by JesterMug on 29/9/2026.
//

import SwiftUI
import SwiftData

private struct HealthRow: View {
	let title: String
	let feeds: String
	let symbol: String
	
	var body: some View {
		Label {
			VStack(alignment: .leading) {
				Text(title)
				Text(feeds)
					.font(.subheadline)
					.foregroundStyle(.secondary)
			}
		} icon: {
			Image(systemName: symbol)
		}.accessibilityElement(children: .combine)
	}
}

struct HealthAccessView: View {
	@Environment(\.modelContext) private var context
	@State private var isRequesting = false
	@State private var errorMessage: String?
	@Environment(ProgressionStore.self) private var store
	
	var body: some View {
		List {
			Section {
				HealthRow(title: "Workouts", feeds: "Strength and Agility", symbol: "figure.run")
				HealthRow(title: "Heart rate and effort in workouts", feeds: "Strength and Agility", symbol: "heart.text.square")
				HealthRow(title: "Steps", feeds: "Agility", symbol: "figure.walk")
				HealthRow(title: "VO2 max", feeds: "Agility", symbol: "lungs.fill")
				HealthRow(title: "Heart rate variability", feeds: "Vitality", symbol: "waveform.path.ecg")
				HealthRow(title: "Resting heart rate", feeds: "Vitality", symbol: "heart.fill")
				HealthRow(title: "Sleep", feeds: "Vitality", symbol: "bed.double.fill")
				HealthRow(title: "Mindful minutes", feeds: "Vitality", symbol: "brain.head.profile")
				HealthRow(title: "Date of birth", feeds: "Estimates your maximum heart rate", symbol: "calendar")
			} footer: {
				VStack(alignment: .leading) {
					Text("Read only. Nothing is written back to Health, and none of it leaves your phone.")
						.font(.subheadline)
						.foregroundStyle(.secondary)
					
					if let errorMessage {
						Text(errorMessage)
							.font(.subheadline)
					}
				}
			}
		}
		.navigationTitle("What the System reads")
		.navigationBarTitleDisplayMode(.large)
		.safeAreaInset(edge: .bottom) {
			VStack {
				Button {
					Task {
						isRequesting = true
						try? await store.health.requestAuthorization()
						do {
							try PlayerSetup.createIfNeeded(in: context)
							await store.sync()
						} catch {
							errorMessage = "Couldn't set up your profile. Try again."
						}
						
						isRequesting = false
					}
				} label: {
					Text("Continue").frame(maxWidth: .infinity)
				}
				.buttonStyle(.glassProminent)
				.tint(.accentFill)
				.controlSize(.large)
				.padding()
				.disabled(isRequesting)
			}
		}
	}
}
