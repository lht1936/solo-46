import Foundation

struct DailyStats: Codable, Identifiable {
    let id: UUID
    let date: Date
    var totalCharacters: Int
    var deleteCount: Int
    var typingDuration: TimeInterval
    var appTypingTimes: [AppCategory: TimeInterval]
    var typingSpeedSamples: [Double]
    
    init(date: Date = Date()) {
        self.id = UUID()
        self.date = date
        self.totalCharacters = 0
        self.deleteCount = 0
        self.typingDuration = 0
        self.appTypingTimes = [:]
        self.typingSpeedSamples = []
    }
    
    var averageSpeed: Double {
        guard !typingSpeedSamples.isEmpty else { return 0 }
        return typingSpeedSamples.reduce(0, +) / Double(typingSpeedSamples.isEmpty ? 1 : typingSpeedSamples.count)
    }
    
    var deleteRate: Double {
        guard totalCharacters > 0 else { return 0 }
        return Double(deleteCount) / Double(totalCharacters + deleteCount)
    }
    
    func typingTime(for category: AppCategory) -> TimeInterval {
        return appTypingTimes[category] ?? 0
    }
    
    mutating func addTypingTime(_ duration: TimeInterval, for category: AppCategory) {
        appTypingTimes[category, default: 0] += duration
    }
}

struct AppUsageRecord: Codable {
    let bundleIdentifier: String?
    let appName: String?
    let startTime: Date
    var endTime: Date?
    var characterCount: Int
    var deleteCount: Int
}
