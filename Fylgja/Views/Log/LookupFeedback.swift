//
//  LookupFeedback.swift
//  Fylgja
//
//  Created by JesterMug on 12/10/2026.
//

import SwiftUI

/// Counts down to when Open Food Facts accepts requests again
struct RetryCountdown<Content: View>: View {
	let until: Date
	@ViewBuilder let content: (_ secondsLeft: Int) -> Content

    var body: some View {
		TimelineView(.periodic(from: .now, by: 1)) { context in
			content(max(0, Int(until.timeIntervalSince(context.date).rounded(.up))))
		}
    }
}

extension LookupProblem {
	var title: String {
		switch self {
		case .notFound:
			"Not in the database"
		case .offline:
			"You're offline"
		case .rateLimited:
			"Too many lookups, briefly"
		case .failed:
			"Couldn't reach Open Food Facts"
		}
	}
	
	var systemImage: String {
		switch self {
		case .notFound:
			"barcode"
		case .offline:
			"wifi.slash"
		case .rateLimited:
			"hourglass"
		case .failed:
			"exclamationmark.icloud"
		}
	}
}

/// What happened and what to do next
struct LookupProblemMessage: View {
	let problem: LookupProblem
	
	var body: some View {
		switch problem {
		case .notFound:
			Text("Open Food Facts is filled in by the public, and new or local products are often missing. Try searching by name instead.")
		case .offline:
			Text("Foods you've logged before still load without a connection. This one needs Open Food Facts.")
		case .rateLimited(let until):
			RetryCountdown(until: until) { secondsLeft in
				if secondsLeft > 0 {
					Text("Open Food Facts allows 15 lookups a minute. Try again in ^[\(secondsLeft) second](inflect: true).")
				} else {
					Text("You can try again now.")
				}
			}
		case .failed:
			Text("The request didn't go through. Check your connection and try again.")
		}
	}
}

struct LookupProblemRow: View {
	let problem: LookupProblem
	
	var body: some View {
		Label {
			VStack(alignment: .leading, spacing: 4) {
				Text(problem.title)
					.font(.headline)
				LookupProblemMessage(problem: problem)
					.font(.subheadline)
					.foregroundStyle(.secondary)
			}
		} icon: {
			Image(systemName: problem.systemImage)
				.foregroundStyle(.secondary)
		}
		.accessibilityElement(children: .combine)
	}
}
