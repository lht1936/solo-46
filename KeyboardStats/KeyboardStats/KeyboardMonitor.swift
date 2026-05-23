import Foundation
import AppKit
import CoreGraphics

class KeyboardMonitor: ObservableObject {
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var lastKeyTime: Date?
    private var currentAppUsage: AppUsageRecord?
    private var typingStartTime: Date?
    private var windowObserver: NSObjectProtocol?
    
    @Published var isMonitoring = false
    @Published var permissionGranted = false
    @Published var monitoringError: String?
    
    private let statsManager: StatsManager
    
    init(statsManager: StatsManager) {
        self.statsManager = statsManager
        checkPermissions()
        setupAppChangeObserver()
    }
    
    func checkPermissions() {
        DispatchQueue.main.async { [weak self] in
            let trusted = AXIsProcessTrusted()
            self?.permissionGranted = trusted
        }
    }
    
    func requestPermissions() {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        AXIsProcessTrustedWithOptions(options)
        checkPermissions()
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
                DispatchQueue.main.async {
                    self.statsManager.addTypingTime(duration, for: category)
                }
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
        
        checkPermissions()
        
        guard permissionGranted else {
            requestPermissions()
            return
        }
        
        let eventMask = (1 << CGEventType.keyDown.rawValue)
        
        eventTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(eventMask),
            callback: { proxy, type, event, refcon in
                guard let refcon = refcon else { return Unmanaged.passUnretained(event) }
                let monitor = Unmanaged<KeyboardMonitor>.fromOpaque(refcon).takeUnretainedValue()
                monitor.handleCGEvent(type: type, event: event)
                return Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        )
        
        guard let eventTap = eventTap else {
            checkPermissions()
            return
        }
        
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, eventTap, 0)
        
        guard let runLoopSource = runLoopSource else {
            return
        }
        
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: eventTap, enable: true)
        
        isMonitoring = true
        
        if let currentApp = NSWorkspace.shared.frontmostApplication {
            currentAppUsage = AppUsageRecord(
                bundleIdentifier: currentApp.bundleIdentifier,
                appName: currentApp.localizedName,
                startTime: Date(),
                endTime: nil,
                characterCount: 0,
                deleteCount: 0
            )
        }
    }
    
    func stopMonitoring() {
        if let eventTap = eventTap {
            CGEvent.tapEnable(tap: eventTap, enable: false)
            if let runLoopSource = runLoopSource {
                CFRunLoopRemoveSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
            }
            CFMachPortInvalidate(eventTap)
            self.eventTap = nil
            self.runLoopSource = nil
        }
        isMonitoring = false
        currentAppUsage = nil
        lastKeyTime = nil
        typingStartTime = nil
    }
    
    private func handleCGEvent(type: CGEventType, event: CGEvent) {
        guard type == .keyDown else { return }
        
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        let isDelete = (keyCode == 51 || keyCode == 117)
        
        let now = Date()
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            if let lastTime = self.lastKeyTime {
                let interval = now.timeIntervalSince(lastTime)
                if interval < 2.0 {
                    if self.typingStartTime == nil {
                        self.typingStartTime = lastTime
                    }
                    self.calculateTypingSpeed(at: now)
                } else {
                    self.typingStartTime = nil
                }
            }
            self.lastKeyTime = now
            
            if isDelete {
                self.statsManager.recordDelete()
                self.currentAppUsage?.deleteCount += 1
            } else {
                self.statsManager.recordCharacter()
                self.currentAppUsage?.characterCount += 1
            }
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
    
    func openSystemPreferences() {
        let prefpaneURL = URL(fileURLWithPath: "/System/Library/PreferencePanes/Security.prefPane")
        if NSWorkspace.shared.open(prefpaneURL) {
            return
        }
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy") {
            NSWorkspace.shared.open(url)
        }
    }
    
    deinit {
        stopMonitoring()
        if let observer = windowObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
    }
}
