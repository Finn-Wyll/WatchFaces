import SwiftUI
import WatchKit

/// Full-screen animated face. Tap to trigger the activation sequence,
/// turn the Digital Crown to cycle colour themes.
struct FaceView: View {
    @Environment(\.isLuminanceReduced) private var dimmed
    @AppStorage("themeIndex") private var themeIndex = 0
    @State private var crown: Double = 0
    @State private var bootStart = Date()
    @State private var pulseStart: Date?

    var body: some View {
        TimelineView(.animation(minimumInterval: dimmed ? 1 : nil, paused: false)) { context in
            Canvas { ctx, size in
                let level = WKInterfaceDevice.current().batteryLevel
                FaceRenderer(
                    date: context.date,
                    bootStart: bootStart,
                    tapPulseStart: pulseStart,
                    theme: Theme.all[themeIndex % Theme.all.count],
                    dimmed: dimmed,
                    battery: level < 0 ? 1 : Double(level)
                ).draw(in: &ctx, size: size)
            }
        }
        .ignoresSafeArea()
        .background(Color.black)
        .persistentSystemOverlays(.hidden)
        .contentShape(Rectangle())
        .onTapGesture {
            pulseStart = Date()
            WKInterfaceDevice.current().play(.start)
        }
        .focusable()
        .digitalCrownRotation(
            $crown,
            from: 0,
            through: Double(Theme.all.count),
            by: 1,
            sensitivity: .low,
            isContinuous: true,
            isHapticFeedbackEnabled: true
        )
        .onChange(of: crown) { _, newValue in
            let index = Int(newValue.rounded()) % Theme.all.count
            if index != themeIndex {
                themeIndex = index
                pulseStart = Date()
            }
        }
        .onAppear {
            WKInterfaceDevice.current().isBatteryMonitoringEnabled = true
            crown = Double(themeIndex)
            bootStart = Date()
        }
    }
}
