import AVFoundation
import CoreImage
import SwiftUI

final class CameraManager: NSObject, ObservableObject {
    @Published var authorizationStatus: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @Published var isRunning: Bool = false
    @Published var cameraPosition: AVCaptureDevice.Position = .front
    @Published var errorMessage: String?
    @Published var previewImage: CGImage?

    let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "com.backalign.camera.session")
    private let videoOutputQueue = DispatchQueue(label: "com.backalign.camera.output")
    private let videoOutput = AVCaptureVideoDataOutput()
    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])
    private var isConfigured = false
    private var frameCounter = 0

    var onFrameCaptured: ((CVPixelBuffer) -> Void)?

    func requestAccessAndStart() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        DispatchQueue.main.async {
            self.authorizationStatus = status
            self.errorMessage = nil
        }

        switch status {
        case .authorized:
            startSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    self?.authorizationStatus = granted ? .authorized : .denied
                    if !granted {
                        self?.errorMessage = "Camera permission was denied. Enable Camera access in iPhone Settings → BackAlign."
                    }
                }
                if granted {
                    self?.startSession()
                }
            }
        case .denied, .restricted:
            DispatchQueue.main.async {
                self.errorMessage = "Camera access is turned off. Open iPhone Settings → BackAlign and enable Camera."
            }
        @unknown default:
            break
        }
    }

    func startSession() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if !self.isConfigured {
                self.configureSession(position: self.cameraPosition)
            }
            if !self.session.isRunning {
                self.session.startRunning()
                let running = self.session.isRunning
                DispatchQueue.main.async {
                    self.isRunning = running
                }
            }
        }
    }

    func stopSession() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if self.session.isRunning {
                self.session.stopRunning()
                DispatchQueue.main.async {
                    self.isRunning = false
                }
            }
        }
    }

    func toggleCamera() {
        let nextPosition: AVCaptureDevice.Position = (cameraPosition == .front) ? .back : .front
        DispatchQueue.main.async {
            self.cameraPosition = nextPosition
        }
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.configureSession(position: nextPosition)
            if !self.session.isRunning {
                self.session.startRunning()
            }
            DispatchQueue.main.async {
                self.isRunning = self.session.isRunning
            }
        }
    }

    private func configureSession(position: AVCaptureDevice.Position) {
        session.beginConfiguration()
        defer { session.commitConfiguration() }

        if session.canSetSessionPreset(.hd1280x720) {
            session.sessionPreset = .hd1280x720
        } else if session.canSetSessionPreset(.high) {
            session.sessionPreset = .high
        }

        for input in session.inputs {
            session.removeInput(input)
        }

        let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position)
            ?? AVCaptureDevice.default(.builtInTrueDepthCamera, for: .video, position: position)
            ?? AVCaptureDevice.default(for: .video)

        guard let captureDevice = device else {
            DispatchQueue.main.async {
                self.errorMessage = "No camera found on this device. Tap Demo to preview posture tracking."
            }
            return
        }

        do {
            let input = try AVCaptureDeviceInput(device: captureDevice)
            guard session.canAddInput(input) else {
                DispatchQueue.main.async {
                    self.errorMessage = "Unable to attach camera input."
                }
                return
            }
            session.addInput(input)
        } catch {
            DispatchQueue.main.async {
                self.errorMessage = "Camera setup failed: \(error.localizedDescription)"
            }
            return
        }

        if !session.outputs.contains(videoOutput) {
            videoOutput.alwaysDiscardsLateVideoFrames = true
            videoOutput.videoSettings = [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
            ]
            videoOutput.setSampleBufferDelegate(self, queue: videoOutputQueue)
            if session.canAddOutput(videoOutput) {
                session.addOutput(videoOutput)
            }
        }

        if let connection = videoOutput.connection(with: .video) {
            if connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
            if connection.isVideoMirroringSupported {
                connection.isVideoMirrored = (position == .front)
            }
        }

        isConfigured = true
        DispatchQueue.main.async {
            self.errorMessage = nil
        }
    }
}

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            return
        }

        frameCounter += 1

        // Render live Metal-backed CGImage directly to SwiftUI for 100% reliable preview
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        if let cgImage = ciContext.createCGImage(ciImage, from: ciImage.extent) {
            DispatchQueue.main.async {
                self.previewImage = cgImage
            }
        }

        // Run Vision body pose inference every 3rd frame (~10 FPS)
        if frameCounter % 3 == 0 {
            onFrameCaptured?(pixelBuffer)
        }
    }
}
