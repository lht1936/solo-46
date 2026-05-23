# KeyboardStats - 键盘输入统计应用

一个 macOS 键盘输入统计应用，用于统计每日键盘输入数据，包括打字总字数、平均速度、删除键使用率和各应用打字时长占比。

## 功能特性

- 📊 **打字总字数统计** - 统计每日输入的字符总数
- ⚡ **平均打字速度** - 以 CPM (Characters Per Minute) 计算
- 🗑️ **删除键使用率** - 统计回删键的使用频率
- 📱 **应用分类统计** - 按应用类型统计打字时长：
  - 写代码（Xcode, VS Code, IDEs 等）
  - 写文档（Word, Pages, Notion 等）
  - 聊天（WeChat, QQ, Slack 等）
  - 浏览网页（Safari, Chrome 等）
  - 其他应用

## 隐私说明

- 🔒 **不记录具体输入内容** - 仅统计按键次数和时长
- 💾 **本地数据存储** - 所有数据保存在本地 UserDefaults
- 🌐 **无网络连接** - 应用不进行任何网络请求

## 系统要求

- macOS 14.0 或更高版本（支持 macOS 26 Sequoia）
- Xcode 15.0 或更高版本

## 使用方法

### 1. 打开项目
```bash
open KeyboardStats.xcodeproj
```

### 2. 权限配置说明

⚠️ **重要**：应用使用 `CGEventTap` 进行全局键盘监听，需要**辅助功能权限**（不是输入监控权限）。

#### 首次运行授权步骤：

1. 在 Xcode 中点击 Run 运行应用
2. macOS 会弹出提示请求辅助功能权限
3. 点击 **"打开系统设置"**
4. 在 **"隐私与安全性"** → **"辅助功能"** 中
5. 启用 **KeyboardStats** 的开关
6. **重启应用** 使权限生效

#### 如果没有弹出权限提示：

可以在应用界面点击 **"打开系统设置"** 按钮，手动前往：
- 系统设置 → 隐私与安全性 → 辅助功能 → 添加并启用 KeyboardStats

### 3. 开始使用

1. 打开应用后点击 **"开始监控"** 按钮
2. 状态指示灯变为绿色表示监控正常
3. 正常使用键盘，数据会自动统计
4. 可以随时暂停/恢复监控

## 常见问题

### Q: 点击开始监控后没有反应？
A: 检查是否授予了辅助功能权限，授权后需要重启应用。

### Q: 状态栏显示"需要权限"？
A: 权限未正确授予，请在系统设置中检查辅助功能权限。

### Q: 数据没有实时更新？
A: 统计数据会在每次按键时更新，如果没有更新请检查权限设置。

## 技术实现

- 使用 `CGEventTap` 进行低级别键盘事件监听
- 使用 `NSWorkspace` 跟踪活跃应用变化
- 使用 `UserDefaults` 进行本地数据持久化
- SwiftUI 构建响应式界面

## 项目结构

```
KeyboardStats/
├── KeyboardStats/
│   ├── KeyboardStatsApp.swift      # 应用入口
│   ├── KeyboardStats.entitlements # 权限配置
│   ├── KeyboardMonitor.swift    # 键盘监听器
│   ├── StatsManager.swift       # 数据统计管理器
│   ├── StatsView.swift        # 主界面视图
│   ├── AppCategory.swift      # 应用分类定义
│   ├── DailyStats.swift       # 每日统计数据模型
│   └── Assets.xcassets/      # 资源文件
```

## 核心文件说明

### [KeyboardMonitor.swift
负责监听全局键盘事件，不记录具体按键内容，只统计：
- 普通按键次数
- 删除键次数
- 跟踪当前活跃应用
- 计算打字速度

### [StatsManager.swift](file:///Users/linhongting/Documents/solo-46/KeyboardStats/KeyboardStats/StatsManager.swift)
- 管理每日统计数据
- 数据持久化存储
- 计算各类统计指标

### [StatsView.swift](file:///Users/linhongting/Documents/solo-46/KeyboardStats/KeyboardStats/StatsView.swift)
- SwiftUI 主界面
- 展示各类统计数据
- 可视化图表展示

## 数据存储

统计数据存储在 UserDefaults 中，key 为 `KeyboardStats_HistoricalData`

## 注意事项

1. **权限问题**：必须授予输入监控权限后需要重启应用才能生效
2. **沙盒限制**：App Sandbox 环境下可能需要额外配置
3. **隐私保护**：应用不会记录任何具体的输入内容
4. **数据安全**：所有数据仅保存在本地

## 开发说明

- 应用支持 macOS 14+ (Sonoma) 及以上版本
- 使用 SwiftUI 框架开发
- 遵循 MVVM 架构

## 许可证

本项目仅供学习和个人使用。
