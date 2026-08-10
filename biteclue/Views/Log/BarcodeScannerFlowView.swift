//
//  BarcodeScannerFlowView.swift
//  biteclue
//
//  Live camera scan → barcode lookup → product detail, with graceful
//  fallbacks for denied permissions, missing cameras, offline lookups, and
//  products that aren't in the database.
//

import SwiftUI
import UIKit

struct BarcodeScannerFlowView: View {
    @State private var viewModel = BarcodeScanViewModel()
    @State private var permissionGranted: Bool?
    @State private var scannedResult: FoodSearchResult?

    var body: some View {
        Group {
            switch permissionGranted {
            case nil:
                LoadingView(message: "Requesting camera access…")
            case false:
                permissionDeniedView
            case .some(true):
                scannerContent
            }
        }
        .navigationTitle("Scan Barcode")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            let granted = await viewModel.scannerService.requestPermissionIfNeeded()
            permissionGranted = granted
            if granted {
                startScanning()
            }
        }
        .onDisappear { viewModel.scannerService.stop() }
        .onChange(of: viewModel.state) { _, newState in
            if case .found(let result) = newState {
                viewModel.scannerService.stop()
                scannedResult = result
            }
        }
        .onChange(of: scannedResult) { _, newValue in
            if newValue == nil {
                viewModel.reset()
                if permissionGranted == true { startScanning() }
            }
        }
        .navigationDestination(item: $scannedResult) { result in
            ProductDetailView(result: result)
        }
    }

    private func startScanning() {
        viewModel.scannerService.start { code in
            viewModel.handleScannedCode(code)
        }
    }

    @ViewBuilder
    private var scannerContent: some View {
        ZStack {
            CameraPreviewView(session: viewModel.scannerService.session)
                .ignoresSafeArea()

            viewfinderOverlay

            VStack {
                Spacer()
                statusBar
            }
        }
    }

    private var viewfinderOverlay: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .stroke(.white.opacity(0.85), lineWidth: 3)
            .frame(width: 260, height: 160)
            .shadow(radius: 4)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var statusBar: some View {
        switch viewModel.state {
        case .scanning:
            if let error = viewModel.scannerService.errorMessage {
                EmptyStateView(systemImage: "camera.metering.unknown", title: "Camera unavailable", message: error)
                    .cardStyle()
                    .padding()
            } else {
                Text("Point your camera at a barcode")
                    .font(.subheadline)
                    .foregroundStyle(.white)
                    .padding()
                    .background(.black.opacity(0.6), in: Capsule())
                    .padding(.bottom, Theme.Spacing.xl)
            }
        case .lookingUp:
            LoadingView(message: "Looking up product…")
                .cardStyle()
                .padding()
        case .notFound(let barcode):
            notFoundCard(barcode: barcode)
        case .error(let message):
            errorCard(message: message)
        case .found:
            EmptyView()
        }
    }

    private func notFoundCard(barcode: String) -> some View {
        VStack(spacing: Theme.Spacing.sm) {
            Text("We couldn't find this product")
                .font(.headline)
            Text("Barcode \(barcode) isn't in the food database yet.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            HStack(spacing: Theme.Spacing.sm) {
                Button("Scan Again") { viewModel.reset(); startScanning() }
                    .buttonStyle(.bordered)
                NavigationLink("Enter Manually") {
                    ManualFoodEntryView()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .cardStyle()
        .padding()
    }

    private func errorCard(message: String) -> some View {
        VStack(spacing: Theme.Spacing.sm) {
            Text("Lookup failed")
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Try Again") { viewModel.reset(); startScanning() }
                .buttonStyle(.borderedProminent)
        }
        .cardStyle()
        .padding()
    }

    private var permissionDeniedView: some View {
        EmptyStateView(
            systemImage: "camera.fill",
            title: "Camera access needed",
            message: "BiteClue needs camera access to scan barcodes. You can enable it in Settings.",
            actionTitle: "Open Settings"
        ) {
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        }
    }
}
