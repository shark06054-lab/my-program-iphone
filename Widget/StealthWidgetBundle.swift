import WidgetKit
import SwiftUI

@main
struct StealthWidgetBundle: WidgetBundle {
    var body: some Widget {
        StealthLiveActivityWidget()
        LockScreenCircleWidget()
    }
}