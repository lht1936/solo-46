import SwiftUI

@main
struct KeyboardStatsApp: App {
    @StateObject private var statsManager = StatsManager()
    @StateObject private var keyboardMonitor: KeyboardMonitor
    @Environment(\.scenePhase) private var scenePhase
    
    init() {
        let manager = StatsManager()
        _statsManager = StateObject(wrappedValue: manager)
        _keyboardMonitor = StateObject(wrappedValue: KeyboardMonitor(statsManager: manager))
    }
    
    var body: some Scene {
        WindowGroup {
            StatsView(statsManager: statsManager, keyboardMonitor: keyboardMonitor)
                .frame(minWidth: 450, minHeight: 700)
                .onChange(of: scenePhase) { oldPhase, newPhase in
                    if newPhase == .active {
                        keyboardMonitor.checkPermissions()
                    }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}
