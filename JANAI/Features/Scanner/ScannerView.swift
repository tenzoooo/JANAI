//
//  ScannerView.swift
//  JANAI
//
//  Created by てんぞおおおお on 2025/08/10.
//
// Requires: NSCameraUsageDescription

import SwiftUI
import AVFoundation

/// A view that presents a live camera preview and detects barcodes (EAN-13, EAN-8 and QR).
/// Once a code is detected it calls the `onCode` callback and suppresses duplicates
/// for a short period (2 seconds). Camera permission must be declared in Info.plist.
struct ScannerView: UIViewControllerRepresentable {
    typealias UIViewControllerType = ScannerViewController
    
    /// Called when a valid code is scanned.
    var onCode: (String) -> Void
    
    func makeUIViewController(context: Context) -> ScannerViewController {
        let controller = ScannerViewController()
        controller.onCode = onCode
        return controller
    }
    
    func updateUIViewController(_ uiViewController: ScannerViewController, context: Context) {
        // Nothing to update.
    }
}

/// Internal view controller that manages AVFoundation barcode scanning.
final class ScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onCode: ((String) -> Void)?
    private let session = AVCaptureSession()
    private var lastDetectionDate: Date = .distantPast
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configureSession()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        session.startRunning()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        session.stopRunning()
    }
    
    /// Configures the capture session with the device camera and metadata output.
    private func configureSession() {
        guard let videoDevice = AVCaptureDevice.default(for: .video),
              let videoInput = try? AVCaptureDeviceInput(device: videoDevice) else {
            return
        }
        if session.canAddInput(videoInput) {
            session.addInput(videoInput)
        }
        let metadataOutput = AVCaptureMetadataOutput()
        if session.canAddOutput(metadataOutput) {
            session.addOutput(metadataOutput)
            metadataOutput.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
            metadataOutput.metadataObjectTypes = [.ean13, .ean8, .qr]
        }
        let previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.videoGravity = .resizeAspectFill
        previewLayer.frame = view.layer.bounds
        view.layer.addSublayer(previewLayer)
    }
    
    /// Delegate callback invoked when metadata objects are detected.
    func metadataOutput(_ output: AVCaptureMetadataOutput,
                        didOutput metadataObjects: [AVMetadataObject],
                        from connection: AVCaptureConnection) {
        guard let metadataObject = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let codeString = metadataObject.stringValue else {
            return
        }
        let now = Date()
        // Throttle duplicate detections within 2 seconds.
        if now.timeIntervalSince(lastDetectionDate) > 2.0 {
            lastDetectionDate = now
            onCode?(codeString)
        }
    }
}
