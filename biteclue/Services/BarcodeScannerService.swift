//
//  BarcodeScannerService.swift
//  biteclue
//
//  Owns the AVCaptureSession used for live barcode scanning. Kept separate
//  from the SwiftUI view so the camera/session lifecycle and permission
//  handling can be tested and reasoned about independently of layout.
//

import AVFoundation
import Foundation

enum CameraPermissionStatus {
    case authorized
    case denied
    case restricted
    case notDetermined
}

@MainActor
@Observable
final class BarcodeScannerService: NSObject {
    private(set) var permissionStatus: CameraPermissionStatus = .notDetermined
    private(set) var isSessionRunning = false
    var errorMessage: String?

    let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "com.biteclue.barcode-session")
    private var onCodeScanned: ((String) -> Void)?
    private var hasEmittedCode = false
    private var isConfigured = false

    /// Common retail formats. UPC-A codes are reported by AVFoundation as
    /// EAN-13 with a leading zero, so no separate .upce/.upca split is needed
    /// beyond what's listed here.
    static let supportedSymbologies: [AVMetadataObject.ObjectType] = [.ean13, .ean8, .upce]

    @discardableResult
    func requestPermissionIfNeeded() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            permissionStatus = .authorized
            return true
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            permissionStatus = granted ? .authorized : .denied
            return granted
        case .denied:
            permissionStatus = .denied
            return false
        case .restricted:
            permissionStatus = .restricted
            return false
        @unknown default:
            permissionStatus = .denied
            return false
        }
    }

    func start(onCodeScanned: @escaping (String) -> Void) {
        self.onCodeScanned = onCodeScanned
        hasEmittedCode = false
        errorMessage = nil

        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.configureSessionIfNeeded()
            if !self.session.isRunning {
                self.session.startRunning()
            }
            Task { @MainActor in
                self.isSessionRunning = self.session.isRunning
            }
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if self.session.isRunning {
                self.session.stopRunning()
            }
            Task { @MainActor in
                self.isSessionRunning = false
            }
        }
    }

    /// Allows the user to scan another item without leaving the screen.
    func resetForNextScan() {
        hasEmittedCode = false
    }

    private func configureSessionIfNeeded() {
        guard !isConfigured else { return }

        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .high

        guard let device = AVCaptureDevice.default(for: .video) else {
            publishError("This device doesn't have a usable camera.")
            return
        }

        do {
            let input = try AVCaptureDeviceInput(device: device)
            guard session.canAddInput(input) else {
                publishError("Couldn't access the camera.")
                return
            }
            session.addInput(input)
        } catch {
            publishError("Couldn't access the camera.")
            return
        }

        let output = AVCaptureMetadataOutput()
        guard session.canAddOutput(output) else {
            publishError("Couldn't access the camera.")
            return
        }
        session.addOutput(output)
        output.setMetadataObjectsDelegate(self, queue: .main)
        output.metadataObjectTypes = Self.supportedSymbologies

        isConfigured = true
    }

    private func publishError(_ message: String) {
        Task { @MainActor in
            self.errorMessage = message
        }
    }
}

extension BarcodeScannerService: AVCaptureMetadataOutputObjectsDelegate {
    nonisolated func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard let readable = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let value = readable.stringValue else { return }
        Task { @MainActor [weak self] in
            guard let self, !self.hasEmittedCode else { return }
            self.hasEmittedCode = true
            self.onCodeScanned?(value)
        }
    }
}
