import Foundation

enum AppCategory: String, Codable, CaseIterable {
    case coding = "写代码"
    case document = "写文档"
    case chat = "聊天"
    case browsing = "浏览网页"
    case other = "其他"
    
    var icon: String {
        switch self {
        case .coding: return "chevron.left.forwardslash.chevron.right"
        case .document: return "doc.text"
        case .chat: return "message"
        case .browsing: return "safari"
        case .other: return "app"
        }
    }
    
    var color: String {
        switch self {
        case .coding: return "coding"
        case .document: return "document"
        case .chat: return "chat"
        case .browsing: return "browsing"
        case .other: return "other"
        }
    }
}

struct AppClassifier {
    static func classify(bundleIdentifier: String?, appName: String?) -> AppCategory {
        guard let name = appName ?? bundleIdentifier else { return .other }
        let lowercased = name.lowercased()
        
        let codingKeywords = ["xcode", "code", "vim", "emacs", "sublime", "atom", "jetbrains", "idea", "pycharm", "webstorm", "clion", "goland", "androidstudio", "visualstudio", "vscode"]
        let documentKeywords = ["word", "pages", "notion", "obsidian", "evernote", "onenote", "bear", "ulysses", "scrivener", "tex", "latex", "office", "wps", "keynote", "powerpoint", "numbers", "excel"]
        let chatKeywords = ["wechat", "weixin", "qq", "telegram", "slack", "discord", "whatsapp", "messages", "imessage", "skype", "teams", "zoom", "feishu", "dingtalk", "lark", "mail", "thunderbird", "outlook"]
        let browsingKeywords = ["safari", "chrome", "firefox", "edge", "browser", "opera", "brave", "arc"]
        
        for keyword in codingKeywords {
            if lowercased.contains(keyword) {
                return .coding
            }
        }
        
        for keyword in documentKeywords {
            if lowercased.contains(keyword) {
                return .document
            }
        }
        
        for keyword in chatKeywords {
            if lowercased.contains(keyword) {
                return .chat
            }
        }
        
        for keyword in browsingKeywords {
            if lowercased.contains(keyword) {
                return .browsing
            }
        }
        
        return .other
    }
}
