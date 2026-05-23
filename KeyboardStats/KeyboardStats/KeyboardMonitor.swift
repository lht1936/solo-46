import Foundation
import AppKit

class KeyboardMonitor: ObservableObject {
    private var eventMonitor: Any?
    private var lastKeyTime: Date?
    private var currentAppUsage: AppUsageRecord?
    private var typingStartTime: Date?
    private var windowObserver: NSObjectProtocol?
    
    @Published var isMonitoring = false
    
    private let statsManager: StatsManager
    
    init(statsManager: StatsManager) {
        self.statsManager = statsManager
        setupAppChangeObserver()
    }
    
    private func setupAppChangeObserver() {
        windowObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            self?.handleAppChange(notification: notification)
        }
    }
    
    private func handleAppChange(notification: Notification) {
        guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
        
        if let currentUsage = currentAppUsage {
            let endTime = Date()
            let duration = endTime.timeIntervalSince(currentUsage.startTime)
            if duration > 1 && currentUsage.characterCount > 0 {
                let category = AppClassifier.classify(
                    bundleIdentifier: currentUsage.bundleIdentifier,
                    appName: currentUsage.appName
                )
                statsManager.addTypingTime(duration, for: category)
            }
        }
        
        currentAppUsage = AppUsageRecord(
            bundleIdentifier: app.bundleIdentifier,
            appName: app.localizedName,
            startTime: Date(),
            endTime: nil,
            characterCount: 0,
            deleteCount: 0
        )
    }
    
    func startMonitoring() {
        guard !isMonitoring else { return }
        
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            self?.handleKeyEvent(event)
        }
        
        if eventMonitor != nil {
            isMonitoring = true
            handleAppChange(notification: Notification(name: NSWorkspace.didActivateApplicationNotification))
        }
    }
    
    func stopMonitoring() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
        isMonitoring = false
        currentAppUsage = nil
    }
    
    private func handleKeyEvent(_ event: NSEvent) {
        let keyCode = event.keyCode
        let isDelete = (keyCode == 51 || keyCode == 117)
        
        let now = Date()
        
        if let lastTime = lastKeyTime {
            let interval = now.timeIntervalSince(lastTime)
            if interval < 2.0 {
                if typingStartTime == nil {
                    typingStartTime = lastTime
                }
                calculateTypingSpeed(at: now)
            } else {
                typingStartTime = nil
            }
        }
        lastKeyTime = now
        
        if isDelete {
            statsManager.recordDelete()
            currentAppUsage?.deleteCount += 1
        } else {
            statsManager.recordCharacter()
            currentAppUsage?.characterCount += 1
        }
    }
    
    private func calculateTypingSpeed(at time: Date) {
        guard let start = typingStartTime else { return }
        let duration = time.timeIntervalSince(start)
        guard duration > 1 else { return }
        
        let chars = statsManager.characterCountInCurrentSession
        if chars > 10 {
            let cpm = Double(chars) / (duration / 60.0)
            statsManager.addTypingSpeedSample(cpm)
        }
    }
    
    deinit {
        stopMonitoring()
        if let observer = windowObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
    }
}
