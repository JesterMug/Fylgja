//
//  RankProgressView.swift
//  Fylgja
//
//  Created by JesterMug on 8/10/2026.
//

import SwiftUI
import SwiftData

struct RankProgressView: View {
	@Environment(ProgressionStore.self) private var store
	@Query private var profiles: [PlayerProfile]
	
	private var rank: Rank? {
		store.vitAvailable ? (profiles.first?.rank ?? .E) : nil
	}
	
	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: 20) {
				if let rank {
					section("Now and ahead") {
						card(for: rank, state: .current)
						ForEach(ranks(above: rank), id: \.self) { card(for: $0, state: .ahead) }
					}
					let held = ranks(below: rank)
					if !held.isEmpty {
						section("Already held") {
							ForEach(held, id: \.self) { card(for: $0, state: .held) }
						}
					}
				} else {
					unrankedCard
					section("What each rank needs") {
						ForEach(ranks(above: .E), id: \.self) { card(for: $0, state: .ahead) }
					}
				}
			}
			.padding(.horizontal, 20)
			.padding(.top, 6)
			.padding(.bottom, 20)
		}
		.navigationTitle("Rank")
		.navigationBarTitleDisplayMode(.inline)
	}
	
	private func section<Content: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
		VStack(alignment: .leading, spacing: 8) {
			Text(title)
				.font(.subheadline.weight(.semibold))
				.padding(.horizontal, 4)
				.accessibilityAddTraits(.isHeader)
			VStack(spacing: 9) {
				content()
			}
		}
	}
	
	private func card(for rank: Rank, state: RankCard.State) -> some View {
		var requirements: [RankEvaluator.Requirement] = []
		if let gate = RankEvaluator.gate(for: rank) {
			requirements = RankEvaluator.requirements(for: gate, level: store.level, stats: store.stats)
		}
		return RankCard(rank: rank, state: state, detail: detail(for: rank, state: state), requirements: requirements)
	}
	
	private func detail(for rank: Rank, state: RankCard.State) -> String? {
		switch state {
		case .current:
			if let since = profiles.first?.rankChangedAt {
				return "Held since \(since.formatted(.dateTime.day().month(.wide)))."
			}
			return rank == .E ? "Where every player starts." : nil
		case .ahead:
			guard let gate = RankEvaluator.gate(for: rank) else { return nil }
			return RankEvaluator.shortfall(for: gate, level: store.level, stats: store.stats)
		case .held:
			return rank == .E ? "Where every player starts." : nil
		}
	}
	
	private var unrankedCard: some View {
		HStack(alignment: .top, spacing: 13) {
			RankGlyph(rank: nil, size: 44)
				.accessibilityHidden(true)
			VStack(alignment: .leading, spacing: 4) {
				Text("Unranked")
					.font(.subheadline.weight(.semibold))
				Text("Rank needs your recovery. Wear an Apple Watch to bed, and your rank follows from everything already here.")
					.font(.caption)
					.foregroundStyle(.secondary)
			}
		}
		.padding(14)
		.frame(maxWidth: .infinity, alignment: .leading)
		.background(Color.panelFill, in: .rect(cornerRadius: 18))
		.overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(Color.hairline, lineWidth: 0.5) }
		.accessibilityElement(children: .combine)
	}
	
	private func ranks(above rank: Rank) -> [Rank] {
		guard let index = Rank.allCases.firstIndex(of: rank) else { return [] }
		return Array(Rank.allCases[(index + 1)...])
	}
	
	private func ranks(below rank: Rank) -> [Rank] {
		guard let index = Rank.allCases.firstIndex(of: rank) else { return [] }
		return Array(Rank.allCases[..<index].reversed())
	}
}

// MARK: Rank card

private struct RankCard: View {
	enum State {
		case current
		case ahead
		case held
	}
	
	let rank: Rank
	let state: State
	let detail: String?
	let requirements: [RankEvaluator.Requirement]
	
	var body: some View {
		HStack(alignment: .top, spacing: 13) {
			RankGlyph(rank: rank, size: 44, tone: state == .current ? .active : .muted)
				.accessibilityHidden(true)
			VStack(alignment: .leading, spacing: 8) {
				HStack(spacing: 8) {
					Text("Rank \(rank.rawValue)")
						.font(.subheadline.weight(.semibold))
						.foregroundStyle(state == .ahead ? HierarchicalShapeStyle.secondary : .primary)
					switch state {
					case .current:
						Badge(text: "CURRENT", style: .accent)
					case .held:
						Badge(text: "HELD", style: .positive)
					case .ahead:
						EmptyView()
					}
				}
				if let detail {
					Text(detail)
						.font(.caption)
						.foregroundStyle(.secondary)
				}
				if !requirements.isEmpty {
					LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 14, alignment: .leading)], alignment: .leading, spacing: 6) {
						ForEach(requirements) { RequirementChip(requirement: $0) }
					}
				}
			}
			.frame(maxWidth: .infinity, alignment: .leading)
		}
		.padding(14)
		.background {
			RoundedRectangle(cornerRadius: 18)
				.fill(state == .current ? AnyShapeStyle(.tint.opacity(0.16)) : AnyShapeStyle(Color.cardFill))
		}
		.overlay {
			RoundedRectangle(cornerRadius: 18)
				.strokeBorder(state == .current ? AnyShapeStyle(.tint.opacity(0.34)) : AnyShapeStyle(Color.hairline), lineWidth: 0.5)
		}
		.accessibilityElement(children: .ignore)
		.accessibilityLabel(label)
		.accessibilityValue(spokenValue)
	}
	
	private var label: String {
		switch state {
		case .current:
			"Rank \(rank.rawValue), current"
		case .ahead:
			"Rank \(rank.rawValue)"
		case .held:
			"Rank \(rank.rawValue), held"
		}
	}
	
	private var spokenValue: String {
		var parts: [String] = []
		if let detail {
			parts.append(detail)
		}
		for requirement in requirements {
			parts.append("\(requirement.spoken), \(requirement.met ? "met" : "not yet").")
		}
		return parts.joined(separator: " ")
	}
}

private struct RequirementChip: View {
	let requirement: RankEvaluator.Requirement
		
	var body: some View {
		HStack(spacing: 5) {
			Image(systemName: requirement.met ? "checkmark" : "circle.fill")
				.font(.caption2.weight(.heavy))
				.imageScale(.small)
				.foregroundStyle(requirement.met ? Color.green : Color.orange)
			Text(requirement.label)
				.font(.caption2.monospaced())
				.tracking(0.4)
				.foregroundStyle(.secondary)
		}
	}
}

#Preview {
	let demo = try! AppModel.makeDemo()
	NavigationStack {
		RankProgressView()
	}
	.modelContainer(demo.container)
	.environment(demo.store)
	.task { await demo.store.sync() }
}
