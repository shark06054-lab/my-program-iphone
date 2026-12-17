import WidgetKit
import SwiftUI
import AppIntents

// 1. Живий анімований віджет (Live Activity) прямо на екрані блокування
struct StealthLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StealthActivityAttributes.self) { context in
            let isRec = context.state.isRecording
            
            Button(intent: StartUltraWideRecordIntent()) {
                HStack(spacing: 16) {
                    // Анімований індикатор, що пульсує та змінює колір (Cyan -> Red)
                    ZStack {
                        Circle()
                            .stroke(isRec ? Color.red.opacity(0.5) : Color.cyan.opacity(0.5), lineWidth: 3)
                            .frame(width: 46, height: 46)
                        
                        Circle()
                            .fill(isRec ? Color.red : Color.cyan)
                            .frame(width: 28, height: 28)
                            .shadow(color: isRec ? .red : .cyan, radius: 8)
                        
                        Image(systemName: isRec ? "record.circle.fill" : "camera.aperture")
                            .foregroundColor(.black)
                            .font(.system(size: 16, weight: .bold))
                    }
                    // Вбудована iOS-анімація руху/пульсації на Lock Screen
                    .symbolEffect(.pulse, options: .repeating)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(isRec ? "ЗАПИС ІДЕ • 0.5x" : "ULTRA WIDE 0.5x")
                            .font(.system(.headline, design: .monospaced).bold())
                            .foregroundColor(isRec ? .red : .cyan)
                        
                        // Живий таймер, який безперервно рухається на екрані блокування
                        if isRec {
                            Text(timerInterval: Date()...Date().addingTimeInterval(3600), countsDown: false)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(.white)
                        } else {
                            Text("Тапни для миттєвого запису 60 FPS")
                                .font(.caption2)
                                .foregroundColor(.white.opacity(0.8))
                        }
                    }
                    Spacer()
                }
                .padding()
                .background(Color.black.opacity(0.85))
            }
            .buttonStyle(.plain)
            .activityBackgroundTint(Color.black.opacity(0.85))
        } dynamicIsland: { context in
            let isRec = context.state.isRecording
            return DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    Button(intent: StartUltraWideRecordIntent()) {
                        Label(isRec ? "REC 0.5x 60FPS" : "Старт 0.5x 60FPS", systemImage: "record.circle")
                            .foregroundColor(isRec ? .red : .cyan)
                    }
                }
            } compactLeading: {
                Image(systemName: "camera.aperture")
                    .foregroundColor(isRec ? .red : .cyan)
                    .symbolEffect(.pulse, options: .repeating)
            } compactTrailing: {
                Text(isRec ? "REC" : "0.5x")
                    .font(.caption2.bold())
                    .foregroundColor(isRec ? .red : .cyan)
            } minimal: {
                Circle().fill(isRec ? Color.red : Color.cyan)
            }
        }
    }
}

// 2. Звичайний круглий віджет під годинник на екрані блокування
struct LockScreenQuickProvider: TimelineProvider {
    func placeholder(in context: Context) -> QuickEntry { QuickEntry(date: Date(), isRec: false) }
    func getSnapshot(in context: Context, completion: @escaping (QuickEntry) -> Void) {
        completion(QuickEntry(date: Date(), isRec: false))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<QuickEntry>) -> Void) {
        let isRec = SharedConfig.defaults?.bool(forKey: SharedConfig.isRecordingKey) ?? false
        let entry = QuickEntry(date: Date(), isRec: isRec)
        completion(Timeline(entries: [entry], policy: .never))
    }
}

struct QuickEntry: TimelineEntry {
    let date: Date
    let isRec: Bool
}

struct LockScreenCircleWidget: Widget {
    let kind = "LockScreenCircleWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LockScreenQuickProvider()) { entry in
            Button(intent: StartUltraWideRecordIntent()) {
                ZStack {
                    AccessoryWidgetBackground()
                    Circle()
                        .fill(entry.isRec ? Color.red : Color.cyan)
                        .padding(6)
                    Text("0.5")
                        .font(.system(size: 13, weight: .black, design: .monospaced))
                        .foregroundColor(.black)
                }
            }
            .buttonStyle(.plain)
            .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("0.5x 60FPS Старт")
        .description("Натисни для зміни кольору та миттєвого запису.")
        .supportedFamilies([.accessoryCircular])
    }
}