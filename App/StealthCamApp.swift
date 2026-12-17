import SwiftUI

@main
struct StealthCamApp: App {
    @StateObject private var recorder = UltraWideRecorder()
    @Environment(\.scenePhase) private var scenePhase
    
    var body: some Scene {
        WindowGroup {
            ZStack {
                Color.black.ignoresSafeArea()
                
                CameraPreviewView(session: recorder.session)
                    .ignoresSafeArea()
                    .opacity(recorder.isStealthBlackout ? 0.0 : 1.0)
                
                VStack {
                    HStack {
                        Circle()
                            .fill(recorder.isRecording ? Color.red : Color.cyan)
                            .frame(width: 12, height: 12)
                        Text(recorder.isRecording ? "REC \(recorder.recordingSeconds)s" : recorder.statusText)
                            .font(.system(.caption, design: .monospaced).bold())
                            .foregroundColor(.white)
                        Spacer()
                        Button(action: { recorder.isStealthBlackout.toggle() }) {
                            Image(systemName: recorder.isStealthBlackout ? "eye.slash.fill" : "eye.fill")
                                .foregroundColor(.white)
                                .padding(10)
                                .background(.ultraThinMaterial)
                                .clipShape(Circle())
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 50)
                    
                    Spacer()
                    
                    // Кнопка закріплення анімованого віджета на Lock Screen
                    Button(action: { recorder.launchLockScreenLiveWidget() }) {
                        Label("Закріпити живий віджет на Lock Screen", systemImage: "lock.display")
                            .font(.caption.bold())
                            .foregroundColor(.cyan)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(.black.opacity(0.7))
                            .clipShape(Capsule())
                    }
                    .padding(.bottom, 12)
                    
                    // Головна кнопка запису
                    Button(action: { recorder.toggleRecording() }) {
                        ZStack {
                            Circle()
                                .stroke(Color.white, lineWidth: 4)
                                .frame(width: 76, height: 76)
                            RoundedRectangle(cornerRadius: recorder.isRecording ? 8 : 32)
                                .fill(recorder.isRecording ? Color.red : Color.cyan)
                                .frame(width: recorder.isRecording ? 32 : 62, height: recorder.isRecording ? 32 : 62)
                                .animation(.spring(response: 0.3), value: recorder.isRecording)
                        }
                    }
                    .padding(.bottom, 40)
                }
                .opacity(recorder.isStealthBlackout ? 0.15 : 1.0)
            }
            .onAppear { recorder.setupCamera() }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    recorder.checkWidgetTrigger()
                }
            }
            .onOpenURL { _ in
                recorder.startRecording()
            }
        }
    }
}