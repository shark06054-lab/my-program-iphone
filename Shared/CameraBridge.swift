import Foundation
import AppIntents
import ActivityKit

// Спільний App Group (AltStore автоматично підпише та створить групу при встановленні)
enum SharedConfig {
    static let suiteName = "group.com.stealthcam.shared"
    static let triggerKey = "shouldStartRecording"
    static let isRecordingKey = "isCurrentlyRecording"
    
    static var defaults: UserDefaults? {
        UserDefaults(suiteName: suiteName)
    }
}

// Атрибути для живого анімованого віджета (Live Activity) на екрані блокування
struct StealthActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var isRecording: Bool
        var pulsePhase: Int
    }
    var lensMode: String
}

// Інтерактивна кнопка, яка спрацьовує прямо з екрана блокування
struct StartUltraWideRecordIntent: AppIntent {
    static var title: LocalizedStringResource = "Запис 0.5x 60FPS"
    static var openAppWhenRun: Bool = true // Миттєво відкриває камеру в обхід блокування фону
    
    func perform() async throws -> some IntentResult {
        SharedConfig.defaults?.set(true, forKey: SharedConfig.triggerKey)
        SharedConfig.defaults?.set(true, forKey: SharedConfig.isRecordingKey)
        
        // Оновлюємо Live Activity на червоний колір
        let activeState = StealthActivityAttributes.ContentState(isRecording: true, pulsePhase: 1)
        for activity in Activity<StealthActivityAttributes>.activities {
            await activity.update(using: activeState)
        }
        
        return .result()
    }
}