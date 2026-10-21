//
//  NutritionHistory.swift
//  Fylgja
//
//  Created by JesterMug on 12/10/2026.
//

import Foundation

struct LoggedFood {
	let date: Date
	let nutrients: Nutrients
}

struct NutritionDay: Identifiable, Equatable {
	let day: Date
	let isLogged: Bool
	let totals: Nutrients
	
	var id: Date { day }
}

enum NutritionHistory {
	static func days(_ count: Int, of foods: [LoggedFood], through now: Date = .now, calendar: Calendar = .current) -> [NutritionDay] {
		let today = calendar.startOfDay(for: now)
		let foodsByDay = Dictionary(grouping: foods) { calendar.startOfDay(for: $0.date) }
		return (0..<count).reversed().compactMap { offset in
			guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else {
				return nil
			}
			let logged = foodsByDay[day] ?? []
			return NutritionDay(day: day, isLogged: !logged.isEmpty, totals: Nutrients.total(of: logged.map(\.nutrients)))
		}
	}
}

struct NutritionSummary: Equatable {
	let days: Int
	let loggedDays: Int
	let averageProtein: Double?
	let biggestDay: NutritionDay?
	let unloggedDays: [Date]
	
	init(history: [NutritionDay]) {
		let logged = history.filter(\.isLogged)
		let protein = logged.compactMap(\.totals.protein)
		days = history.count
		loggedDays = logged.count
		averageProtein = protein.isEmpty ? nil : protein.reduce(0, +) / Double(protein.count)
		biggestDay = logged
			.filter { $0.totals.energyKcal != nil }
			.max { ($0.totals.energyKcal ?? 0) < ($1.totals.energyKcal ?? 0) }
		unloggedDays = history.filter { !$0.isLogged }.map(\.day)
	}
}
