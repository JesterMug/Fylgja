//
//  DataScannerView.swift
//  Fylgja
//
//  Created by JesterMug on 12/10/2026.
//

import SwiftUI
import Vision
import VisionKit

struct DataScannerView: UIViewControllerRepresentable {
	@Binding var isScanning: Bool
	let onScan: (String) -> Void
	
	func makeUIViewController(context: Context) -> DataScannerViewController {
		let scanner = DataScannerViewController(
			recognizedDataTypes: [.barcode(symbologies: [.ean13, .ean8, .upce])],
			recognizesMultipleItems: false,
			isHighFrameRateTrackingEnabled: false,
			isGuidanceEnabled: true,
			isHighlightingEnabled: true
		)
		scanner.delegate = context.coordinator
		return scanner
	}
	
	func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
		context.coordinator.parent = self
		
		if isScanning, !scanner.isScanning {
			try? scanner.startScanning()
		} else if !isScanning, scanner.isScanning {
			scanner.stopScanning()
		}
	}
	
	static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
		scanner.stopScanning()
	}
	
	func makeCoordinator() -> Coordinator {
		Coordinator(parent: self)
	}
	
	final class Coordinator: NSObject, DataScannerViewControllerDelegate {
		var parent: DataScannerView
		
		init(parent: DataScannerView) {
			self.parent = parent
		}
		
		func dataScanner(_ dataScanner: DataScannerViewController, didAdd addItems: [RecognizedItem], allItems: [RecognizedItem]) {
			for item in addItems {
				guard case .barcode(let barcode) = item, let code = barcode.payloadStringValue else { continue }
				dataScanner.stopScanning()
				parent.isScanning = false
				parent.onScan(code)
				return
			}
		}
	}
}
