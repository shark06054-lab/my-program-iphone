import SwiftUI
import AVFoundation
import Photos
import ActivityKit

@MainActor
class UltraWideRecorder: NSObject, ObservableObject, AVCaptureFileOutputRecordingDelegate {
    @Published var isRecording = false
    @Published var statusText = "Готовий (0.5x • 60 FPS)"
    @Published var isStealthBlackout = false
    @Published var recordingSeconds = 0
    
    let session = AVCaptureSession()
    private let movieOutput = AVCaptureMovieFileOutput()
    private var timer: Timer?
    private var isConfigured = false
    
    func setupCamera() {
        guard !isConfigured else { return }
        session.beginConfiguration()
        session.sessionPreset = .high
        
        // Шукаємо саме надширококутний модуль (0.5x)
        let discovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInUltraWideCamera, .builtInWideAngleCamera],
            mediaType: .video,
            position: .back
        )
        
        guard let device = discovery.devices.first else {
            statusText = "Камеру не знайдено"
            session.commitConfiguration()
            return
        }
        
        do {
            let videoInput = try AVCaptureDeviceInput(device: device)
            if session.canAddInput(videoInput) {
                session.addInput(videoInput)
            }
            
            // Виставляємо рівно 60 FPS
            try device.lockForConfiguration()
            if let format60 = device.formats.last(where: { format in
                format.videoSupportedFrameRateRanges.contains { $0.maxFrameRate >= 60 }
            }) {
                device.activeFormat = format60
                device.activeVideoMinFrameDuration = CMTime(value: 1, timescale: 60)
                device.activeVideoMaxFrameDuration = CMTime(value: 1, timescale: 60)
            }
            device.unlockForConfiguration()
            
            // Додаємо мікрофон
            if let audioDevice = AVCaptureDevice.default(for: .audio),
               let audioInput = try? AVCaptureDeviceInput(device: audioDevice),
               session.canAddInput(audioInput) {
                session.addInput(audioInput)
            }
            
            if session.canAddOutput(movieOutput) {
                session.addOutput(movieOutput)
            }
            
            session.commitConfiguration()
            isConfigured = true
            
            DispatchQueue.global(qos: .userInitiated).async {
                self.session.startRunning()
                DispatchQueue.main.async {
                    self.checkWidgetTrigger()
                }
            }
        } catch {
            statusText = "Помилка камери: \(error.localizedDescription)"
            session.commitConfiguration()
        }
    }
    
    func checkWidgetTrigger() {
        if SharedConfig.defaults?.bool(forKey: SharedConfig.triggerKey) == true {
            SharedConfig.defaults?.set(false, forKey: SharedConfig.triggerKey)
            if !isRecording {
                startRecording()
            }
        }
    }
    
    func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }
    
    func startRecording() {
        guard !isRecording, session.isRunning else { return }
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("UW60_\(Int(Date().timeIntervalSince1970)).mov")
        
        movieOutput.startRecording(to: tempURL, recordingDelegate: self)
        isRecording = true
        recordingSeconds = 0
        statusText = "REC • 0.5x 60FPS"
        SharedConfig.defaults?.set(true, forKey: SharedConfig.isRecordingKey)
        
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            Task { @MainActor in
                self.recordingSeconds += 1
            }
        }
    }
    
    func stopRecording() {
        guard isRecording else { return }
        movieOutput.stopRecording()
        timer?.invalidate()
        isRecording = false
        statusText = "Збереження в галерею..."
        SharedConfig.defaults?.set(false, forKey: SharedConfig.isRecordingKey)
        
        Task {
            let idleState = StealthActivityAttributes.ContentState(isRecording: false, pulsePhase: 0)
            for activity in Activity<StealthActivityAttributes>.activities {
                await activity.update(using: idleState)
            }
        }
    }
    
    nonisolated func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            if status == .authorized || status == .limited {
                PHPhotoLibrary.shared().performChanges({
                    PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: outputFileURL)
                }) { saved, _ in
                    try? FileManager.default.removeItem(at: outputFileURL)
                    Task { @MainActor in
                        self.statusText = saved ? "Збережено в Фото (0.5x 60FPS)" : "Помилка збереження"
                    }
                }
            }
        }
    }
    
    // Запуск живого анімованого віджета на екран блокування
    func launchLockScreenLiveWidget() {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            statusText = "Увімкни Live Activities в налаштуваннях"
            return
        }
        let attributes = StealthActivityAttributes(lensMode: "0.5x • 60 FPS")
        let initialState = StealthActivityAttributes.ContentState(isRecording: isRecording, pulsePhase: 0)
        do {
            _ = try Activity.request(attributes: attributes, content: .init(state: initialState, staleDate: nil))
            statusText = "Живий віджет на екрані блокування!"
        } catch {
            statusText = "Помилка віджета: \(error.localizedDescription)"
        }
    }
}

struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession
    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: UIScreen.main.bounds)
        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.frame = view.bounds
        preview.videoGravity = .resizeAspectFill
        view.layer.addSublayer(preview)
        return view
    }
    func updateUIView(_ uiView: UIView, context: Context) {}
}