import SwiftUI
import WatchKit

/// Full-screen analogue face. Tap to charge the lume,
/// turn the Digital Crown to change the ring finish.
struct FaceView: View {
    @Environment(\.isLuminanceReduced) private var dimmed
    @AppStorage("themeIndex") private var themeIndex = 0
    @State private var crown: Double = 0
    @State private var wakeStart = Date()
    @State private var tapStart: Date?

    var body: some View {
        TimelineView(.animation(minimumInterval: dimmed ? 1 : nil, paused: false)) { context in
            Canvas { ctx, size in
                FaceRenderer(
                    date: context.date,
                    wakeStart: wakeStart,
                    tapStart: tapStart,
                    theme: Theme.all[themeIndex % Theme.all.count],
                    dimmed: dimmed
                ).draw(in: &ctx, size: size)
            }
        }
        .ignoresSafeArea()
        .background(Color.black)
        .persistentSystemOverlays(.hidden)
        .contentShape(Rectangle())
        .onTapGesture {
            tapStart = Date()
            WKInterfaceDevice.current().play(.click)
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
            }
        }
        .onAppear {
            crown = Double(themeIndex)
            wakeStart = Date()
        }
    }
}
