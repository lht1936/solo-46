import Foundation
import SwiftUI

class StatsManager: ObservableObject {
    @Published var currentStats: DailyStats
    @Published var historicalStats: [DailyStats] = []
    
    private var sessionCharacterCount: Int = 0
    private var sessionStartTime: Date = Date()
    
    private let saveKey = "KeyboardStats_HistoricalData"
    
    init() {
        self.currentStats = DailyStats()
        loadHistoricalData()
        checkAndResetDailyStats()
    }
    
    var characterCountInCurrentSession: Int {
        return sessionCharacterCount
    }
    
    func recordCharacter() {
        checkAndResetDailyStats()
        currentStats.totalCharacters += 1
        sessionCharacterCount += 1
        saveCurrentStats()
    }
    
    func recordDelete() {
        checkAndResetDailyStats()
        currentStats.deleteCount += 1
        sessionCharacterCount += 1
        saveCurrentStats()
    }
    
    func addTypingTime(_ duration: TimeInterval, for category: AppCategory) {
        checkAndResetDailyStats()
        currentStats.addTypingTime(duration, for: category)
        currentStats.typingDuration += duration
        saveCurrentStats()
    }
    
    func addTypingSpeedSample(_ speed: Double) {
        checkAndResetDailyStats()
        currentStats.typingSpeedSamples.append(speed)
        if currentStats.typingSpeedSamples.count > 100 {
            currentStats.typingSpeedSamples.removeFirst()
        }
        saveCurrentStats()
    }
    
    private func checkAndResetDailyStats() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let statsDate = calendar.startOfDay(for: currentStats.date)
        
        if today != statsDate {
            if currentStats.totalCharacters > 0 {
                historicalStats.append(currentStats)
                saveHistoricalData()
            }
            currentStats = DailyStats()
            resetSession()
        }
    }
    
    func resetSession() {
        sessionCharacterCount = 0
        sessionStartTime = Date()
    }
    
    func resetAllStats() {
        currentStats = DailyStats()
        historicalStats.removeAll()
        resetSession()
        saveHistoricalData()
    }
    
    private func saveCurrentStats() {
        if let index = historicalStats.firstIndex(where: { Calendar.current.isDate($0.date, inSameDayAs: currentStats.date) }) {
            historicalStats[index] = currentStats
        }
        saveHistoricalData()
    }
    
    private func saveHistoricalData() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let encoded = try? encoder.encode(historicalStats) {
            UserDefaults.standard.set(encoded, forKey: saveKey)
        }
    }
    
    private func loadHistoricalData() {
        if let savedData = UserDefaults.standard.data(forKey: saveKey) {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            if let loaded = try? decoder.decode([DailyStats].self, from: savedData) {
                historicalStats = loaded
                let calendar = Calendar.current
                let today = calendar.startOfDay(for: Date())
                if let todayStats = loaded.first(where: { calendar.isDate($0.date, inSameDayAs: Date()) }) {
                    currentStats = todayStats
                }
            }
        }
    }
    
    func stats(for date: Date) -> DailyStats? {
        let calendar = Calendar.current
        return historicalStats.first { calendar.isDate($0.date, inSameDayAs: date) }
    }
    
    var totalTypingTimeToday: TimeInterval {
        currentStats.typingDuration
    }
    
    var appTimePercentages: [(category: AppCategory, percentage: Double, time: TimeInterval)] {
        let total = currentStats.typingDuration
        guard total > 0 else {
            return AppCategory.allCases.map { ($0, 0, 0) }
        }
        return AppCategory.allCases.map { category in
            let time = currentStats.typingTime(for: category)
            return (category, (time / total) * 100, time)
        }.sorted { $0.percentage > $1.percentage }
    }
}

extension TimeInterval {
    func formattedDuration() -> String {
        let hours = Int(self) / 3600
        let minutes = (Int(self) % 3600) / 60
        
        if hours > 0 {
            return "\(hours)小时\(minutes)分钟"
        } else {
            return "\(minutes)分钟"
        }
    }
}

extension Double {
    func formattedPercentage() -> String {
        return String(format: "%.1f%%", self)
    }
    
    func formattedSpeed() -> String {
        return String(format: "%.0f CPM", self)
    }
}

extension Int {
    func formattedWithSeparator() -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: self)) ?? "\(self)"
    }
}
