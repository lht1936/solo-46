import SwiftUI

struct StatsView: View {
    @ObservedObject var statsManager: StatsManager
    @ObservedObject var keyboardMonitor: KeyboardMonitor
    @State private var showingResetAlert = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HeaderView(
                    isMonitoring: keyboardMonitor.isMonitoring,
                    permissionGranted: keyboardMonitor.permissionGranted,
                    monitoringError: keyboardMonitor.monitoringError,
                    onToggle: {
                        if keyboardMonitor.isMonitoring {
                            keyboardMonitor.stopMonitoring()
                        } else {
                            keyboardMonitor.startMonitoring()
                        }
                    },
                    onOpenPreferences: {
                        keyboardMonitor.openSystemPreferences()
                    },
                    onRefreshPermissions: {
                        keyboardMonitor.checkPermissions()
                    }
                )
                
                TodaySummaryView(stats: statsManager.currentStats)
                
                AppUsageChartView(percentages: statsManager.appTimePercentages)
                
                DetailedStatsView(stats: statsManager.currentStats)
                
                Button(action: {
                    showingResetAlert = true
                }) {
                    Label("重置所有统计数据", systemImage: "arrow.counterclockwise")
                        .foregroundColor(.red)
                }
                .padding(.top, 10)
            }
            .padding()
        }
        .alert("确认重置", isPresented: $showingResetAlert) {
            Button("取消", role: .cancel) { }
            Button("重置", role: .destructive) {
                statsManager.resetAllStats()
            }
        } message: {
            Text("此操作将删除所有历史统计数据，且无法恢复。")
        }
    }
}

struct HeaderView: View {
    let isMonitoring: Bool
    let permissionGranted: Bool
    let monitoringError: String?
    let onToggle: () -> Void
    let onOpenPreferences: () -> Void
    let onRefreshPermissions: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "keyboard")
                .font(.system(size: 48))
                .foregroundColor(.accentColor)
            
            Text("键盘输入统计")
                .font(.title)
                .fontWeight(.bold)
            
            HStack(spacing: 8) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                Text(statusText)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            if !permissionGranted {
                VStack(spacing: 8) {
                    Text("需要辅助功能权限才能监控键盘输入")
                        .font(.caption)
                        .foregroundColor(.orange)
                        .multilineTextAlignment(.center)
                    
                    HStack(spacing: 8) {
                        Button(action: onOpenPreferences) {
                            Label("打开系统设置", systemImage: "gear")
                                .font(.caption)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                                .background(Color.blue.opacity(0.1))
                                .cornerRadius(4)
                        }
                        .buttonStyle(.plain)
                        
                        Button(action: onRefreshPermissions) {
                            Label("检查权限", systemImage: "arrow.clockwise")
                                .font(.caption)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                                .background(Color.green.opacity(0.1))
                                .cornerRadius(4)
                        }
                        .buttonStyle(.plain)
                    }
                    
                    Text("授权后请点击「检查权限」或重启应用")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            Button(action: onToggle) {
                Label(buttonText, 
                      systemImage: isMonitoring ? "pause.fill" : "play.fill")
                    .frame(minWidth: 120)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    .background(buttonColor)
                    .foregroundColor(.white)
                    .cornerRadius(8)
            }
            .buttonStyle(.plain)
            .disabled(!permissionGranted && !isMonitoring)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }
    
    private var statusColor: Color {
        if isMonitoring {
            return .green
        } else if !permissionGranted {
            return .orange
        } else {
            return .red
        }
    }
    
    private var statusText: String {
        if isMonitoring {
            return "正在监控中"
        } else if !permissionGranted {
            return "需要权限"
        } else {
            return "监控已暂停"
        }
    }
    
    private var buttonText: String {
        if !permissionGranted {
            return "需要权限"
        }
        return isMonitoring ? "暂停监控" : "开始监控"
    }
    
    private var buttonColor: Color {
        if !permissionGranted {
            return .gray
        }
        return isMonitoring ? .orange : .accentColor
    }
}

struct TodaySummaryView: View {
    let stats: DailyStats
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("今日概览")
                .font(.headline)
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 16) {
                StatCard(
                    title: "总字数",
                    value: stats.totalCharacters.formattedWithSeparator(),
                    icon: "character.textbox",
                    color: .blue
                )
                
                StatCard(
                    title: "删除次数",
                    value: stats.deleteCount.formattedWithSeparator(),
                    icon: "delete.left",
                    color: .orange
                )
                
                StatCard(
                    title: "平均速度",
                    value: stats.averageSpeed.formattedSpeed(),
                    icon: "speedometer",
                    color: .green
                )
                
                StatCard(
                    title: "删除率",
                    value: (stats.deleteRate * 100).formattedPercentage(),
                    icon: "percent",
                    color: .purple
                )
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Text(value)
                .font(.title2)
                .fontWeight(.semibold)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(8)
    }
}

struct AppUsageChartView: View {
    let percentages: [(category: AppCategory, percentage: Double, time: TimeInterval)]
    
    private let categoryColors: [AppCategory: Color] = [
        .coding: .blue,
        .document: .green,
        .chat: .purple,
        .browsing: .orange,
        .other: .gray
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("各应用打字时长占比")
                .font(.headline)
            
            VStack(spacing: 12) {
                ForEach(percentages, id: \.category) { item in
                    AppUsageBar(
                        category: item.category,
                        percentage: item.percentage,
                        time: item.time,
                        color: categoryColors[item.category] ?? .gray
                    )
                }
            }
            
            HStack {
                Image(systemName: "clock")
                    .foregroundColor(.secondary)
                Text("总打字时长: \(percentages.reduce(0) { $0 + $1.time }.formattedDuration())")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.top, 4)
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }
}

struct AppUsageBar: View {
    let category: AppCategory
    let percentage: Double
    let time: TimeInterval
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Image(systemName: category.icon)
                    .foregroundColor(color)
                    .frame(width: 20)
                Text(category.rawValue)
                    .font(.subheadline)
                Spacer()
                Text("\(percentage.formattedPercentage())")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text("(\(time.formattedDuration()))")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(width: 80, alignment: .trailing)
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(color.opacity(0.2))
                        .frame(height: 8)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(color)
                        .frame(width: max(geometry.size.width * percentage / 100, 4), height: 8)
                }
            }
            .frame(height: 8)
        }
    }
}

struct DetailedStatsView: View {
    let stats: DailyStats
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("详细数据")
                .font(.headline)
            
            VStack(spacing: 0) {
                DetailRow(title: "日期", value: formattedDate(stats.date))
                Divider()
                DetailRow(title: "总按键数", value: (stats.totalCharacters + stats.deleteCount).formattedWithSeparator())
                Divider()
                DetailRow(title: "有效字符", value: stats.totalCharacters.formattedWithSeparator())
                Divider()
                DetailRow(title: "回删次数", value: stats.deleteCount.formattedWithSeparator())
                Divider()
                DetailRow(title: "回删比例", value: (stats.deleteRate * 100).formattedPercentage())
                Divider()
                DetailRow(title: "速度样本数", value: "\(stats.typingSpeedSamples.count) 次")
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter.string(from: date)
    }
}

struct DetailRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
        .padding(.vertical, 8)
    }
}
