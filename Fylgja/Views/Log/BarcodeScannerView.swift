//
//  BarcodeScannerView.swift
//  Fylgja
//
//  Created by JesterMug on 12/10/2026.
//

import SwiftUI
import UIKit
import AVFoundation
import VisionKit

struct BarcodeScannerView: View {
	let onFound: (FoodProduct) -> Void
	
	private enum CameraAccess {
		case checking
		case allowed
		case blocked
	}
	
	private enum Phase: Equatable {
		case scanning
		case resolving(String)
		case problem(code: String, LookupProblem)
	}
	
	@Environment(FoodLogStore.self) private var food
	@Environment(\.openURL) private var openURL
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@State private var cameraAccess = CameraAccess.checking
	@State private var phase = Phase.scanning
	@State private var isScanning = false
	@State private var scans = 0
	@State private var problemsShown = 0
	
	private var resolvingCode: String? {
		if case .resolving(let code) = phase { code } else { nil }
	}
	
	var body: some View {
		content
			.navigationTitle("Scan a barcode")
			.navigationBarTitleDisplayMode(.inline)
			.task {
				cameraAccess = await Self.cameraAccess()
			}
			.task(id: phase) {
				await resolveIfNeeded()
			}
			.sensoryFeedback(.success, trigger: scans)
			.sensoryFeedback(.warning, trigger: problemsShown)
	}
	
	@ViewBuilder
	private var content: some View {
		switch cameraAccess {
		case .checking:
			ProgressView()
		case .blocked:
			cameraOff
		case .allowed:
			switch phase {
			case .scanning, .resolving:
				scanner
			case .problem(let code, let problem):
				problemScreen(code: code, problem: problem)
			}
		}
	}
	
	// MARK: Scanner
	
	private var scanner: some View {
		VStack(spacing: 14) {
			DataScannerView(isScanning: $isScanning, onScan: scanned)
				.onAppear {
					isScanning = true
				}
				.onDisappear {
					isScanning = false
				}
				.overlay {
					viewfinder
				}
				.overlay(alignment: .bottom) {
					NavigationLink(value: FoodRoute.search) {
						Label("Search by name", systemImage: "magnifyingglass")
							.frame(maxWidth: .infinity)
					}
					.buttonStyle(.glass)
					.controlSize(.large)
					.padding(16)
				}
				.clipShape(.rect(cornerRadius: 28))
				.padding(.horizontal, 14)
				.padding(.top, 8)
			
			Text("Product data from [Open Food Facts](https://world.openfoodfacts.org), used under the Open Database License.")
				.font(.caption)
				.foregroundStyle(.secondary)
				.multilineTextAlignment(.center)
				.padding(.horizontal, 24)
		}
		.padding(.bottom, 12)
	}
	
	private var viewfinder: some View {
		ZStack {
			LinearGradient(
				stops: [
					.init(color: .black.opacity(0.5), location: 0),
					.init(color: .clear, location: 0.3),
					.init(color: .clear, location: 0.7),
					.init(color: .black.opacity(0.5), location: 1)
				],
				startPoint: .top,
				endPoint: .bottom
			)
			
			VStack(spacing: 22) {
				Text("Point at the barcode")
					.font(.subheadline)
					.foregroundStyle(.secondary)
				
				if let code = resolvingCode {
					VStack(spacing: 6) {
						Text(code)
							.font(.footnote.monospaced())
							.tracking(2)
							.foregroundStyle(.tint)
						HStack(spacing: 6) {
							ProgressView()
								.controlSize(.small)
							Text("Barcode detected, resolving")
								.font(.footnote)
								.foregroundStyle(.secondary)
						}
					}
					.accessibilityElement(children: .combine)
				}
			}
			.padding(.horizontal, 24)
			.padding(.bottom, 64)
		}
		.environment(\.colorScheme, .dark)
		.allowsHitTesting(false)
	}
	
	private var cameraOff: some View {
		ContentUnavailableView {
			Label("Camera is off for Fylgja", systemImage: "camera")
		} description: {
			Text("Turn on Camera for Fylgja in Settings to scan barcodes, or search for the food by name.")
		} actions: {
			if let settings = URL(string: UIApplication.openSettingsURLString) {
				Button("Open Settings") {
					openURL(settings)
				}
				.buttonStyle(.glassProminent)
			}
			NavigationLink("Search", value: FoodRoute.search)
		}
	}
	
	private func problemScreen(code: String, problem: LookupProblem) -> some View {
		ContentUnavailableView {
			Label(problem.title, systemImage: problem.systemImage)
				.symbolEffect(.bounce, value: problemsShown)
		} description: {
			VStack(spacing: 8) {
				Text(code)
					.font(.body.monospaced())
				LookupProblemMessage(problem: problem)
			}
		} actions: {
			if problem == .notFound {
				NavigationLink("Search by name", value: FoodRoute.search)
					.buttonStyle(.glassProminent)
				Button("Scan again") {
					phase = .scanning
				}
			} else {
				RetryCountdown(until: problem.retryDate ?? .distantPast) { seconds in
					Button("Scan again") {
						phase = .scanning
					}
					.buttonStyle(.glassProminent)
					.disabled(seconds > 0)
				}
				NavigationLink("Search by name", value: FoodRoute.search)
			}
		}
		.onAppear {
			problemsShown += 1
		}
	}
	
	// MARK: Lookup
	
	private func scanned(_ code: String) {
		scans += 1
		phase = .resolving(code)
	}
	
	private func resolveIfNeeded() async {
		guard let code = resolvingCode else { return }
		let lookup = await food.lookup(code)
		guard !Task.isCancelled else { return }
		
		switch lookup {
		case .found(let product):
			phase = .scanning
			onFound(product)
		default:
			if let problem = LookupProblem(lookup) {
				phase = .problem(code: code, problem)
			}
		}
	}
	
	private static func cameraAccess() async -> CameraAccess {
		switch AVCaptureDevice.authorizationStatus(for: .video) {
		case .authorized:
			break
		case .notDetermined:
			guard await AVCaptureDevice.requestAccess(for: .video) else { return .blocked }
		default:
			return .blocked
		}
		return DataScannerViewController.isAvailable ? .allowed : .blocked
	}
}
