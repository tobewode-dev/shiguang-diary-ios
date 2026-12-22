import Foundation
import SwiftUI

// MARK: - Mood

enum DiaryMood: String, Codable, CaseIterable, Identifiable {
    case joyful
    case calm
    case grateful
    case inspired
    case neutral
    case tired
    case anxious
    case sad

    var id: String { rawValue }

    var label: String {
        switch self {
        case .joyful: return "愉悦"
        case .calm: return "平静"
        case .grateful: return "感恩"
        case .inspired: return "灵感"
        case .neutral: return "平淡"
        case .tired: return "疲惫"
        case .anxious: return "焦虑"
        case .sad: return "低落"
        }
    }

    var emoji: String {
        switch self {
        case .joyful: return "☀️"
        case .calm: return "🍃"
        case .grateful: return "💛"
        case .inspired: return "✨"
        case .neutral: return "☁️"
        case .tired: return "🌙"
        case .anxious: return "⚡️"
        case .sad: return "🌧️"
        }
    }

    var symbolName: String {
        switch self {
        case .joyful: return "sun.max.fill"
        case .calm: return "leaf.fill"
        case .grateful: return "heart.fill"
        case .inspired: return "sparkles"
        case .neutral: return "cloud.fill"
        case .tired: return "moon.stars.fill"
        case .anxious: return "bolt.fill"
        case .sad: return "cloud.rain.fill"
        }
    }

    var colorHex: String {
        switch self {
        case .joyful: return "#F59E0B"
        case .calm: return "#10B981"
        case .grateful: return "#E86A5E"
        case .inspired: return "#8B5CF6"
        case .neutral: return "#8B95A5"
        case .tired: return "#6366F1"
        case .anxious: return "#F97316"
        case .sad: return "#3B82F6"
        }
    }

    var color: Color { Color(hex: colorHex) }

    /// Numeric positivity score used in mood trend charts (1..5)
    var score: Double {
        switch self {
        case .joyful: return 5.0
        case .grateful: return 4.7
        case .inspired: return 4.4
        case .calm: return 4.0
        case .neutral: return 3.0
        case .tired: return 2.3
        case .anxious: return 1.8
        case .sad: return 1.2
        }
    }
}

// MARK: - Weather

enum DiaryWeather: String, Codable, CaseIterable, Identifiable {
    case sunny
    case partlyCloudy
    case cloudy
    case rainy
    case stormy
    case windy
    case snowy
    case foggy

    var id: String { rawValue }

    var label: String {
        switch self {
        case .sunny: return "晴朗"
        case .partlyCloudy: return "多云"
        case .cloudy: return "阴天"
        case .rainy: return "小雨"
        case .stormy: return "雷雨"
        case .windy: return "微风"
        case .snowy: return "下雪"
        case .foggy: return "起雾"
        }
    }

    var symbolName: String {
        switch self {
        case .sunny: return "sun.max.fill"
        case .partlyCloudy: return "cloud.sun.fill"
        case .cloudy: return "cloud.fill"
        case .rainy: return "cloud.rain.fill"
        case .stormy: return "cloud.bolt.rain.fill"
        case .windy: return "wind"
        case .snowy: return "snowflake"
        case .foggy: return "cloud.fog.fill"
        }
    }

    var tintColor: Color {
        switch self {
        case .sunny: return Color(hex: "#F59E0B")
        case .partlyCloudy: return Color(hex: "#EA8C55")
        case .cloudy: return Color(hex: "#94A3B8")
        case .rainy: return Color(hex: "#3B82F6")
        case .stormy: return Color(hex: "#6366F1")
        case .windy: return Color(hex: "#14B8A6")
        case .snowy: return Color(hex: "#60A5FA")
        case .foggy: return Color(hex: "#9CA3AF")
        }
    }
}

// MARK: - Attachments & Location

struct AudioAttachment: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var filename: String
    var duration: TimeInterval
    var createdAt: Date = Date()
}

struct DiaryLocation: Codable, Equatable {
    var name: String
    var latitude: Double?
    var longitude: Double?
}

// MARK: - Notebook

struct Notebook: Codable, Identifiable, Equatable, Hashable {
    var id: UUID = UUID()
    var name: String
    var icon: String
    var colorHex: String
    var subtitle: String
    var createdAt: Date = Date()

    var color: Color { Color(hex: colorHex) }

    static let defaultLifeId = UUID(uuidString: "11111111-1111-1111-1111-111111111101")!
    static let defaultReflectionId = UUID(uuidString: "11111111-1111-1111-1111-111111111102")!
    static let defaultTravelId = UUID(uuidString: "11111111-1111-1111-1111-111111111103")!
    static let defaultInspirationId = UUID(uuidString: "11111111-1111-1111-1111-111111111104")!

    static let defaults: [Notebook] = [
        Notebook(id: defaultLifeId, name: "日常拾光", icon: "sun.horizon.fill", colorHex: "#C86D49", subtitle: "生活碎片与温柔瞬间"),
        Notebook(id: defaultReflectionId, name: "晚安复盘", icon: "moon.stars.fill", colorHex: "#6D5B97", subtitle: "睡前沉淀与自我对话"),
        Notebook(id: defaultTravelId, name: "山海游记", icon: "airplane", colorHex: "#2F7D6D", subtitle: "旅途见闻与远方风景"),
        Notebook(id: defaultInspirationId, name: "灵感速记", icon: "lightbulb.fill", colorHex: "#D49B35", subtitle: "阅读摘录与灵光一闪")
    ]

    static let availableIcons: [String] = [
        "sun.horizon.fill", "moon.stars.fill", "airplane", "lightbulb.fill",
        "book.closed.fill", "heart.fill", "leaf.fill", "cup.and.saucer.fill",
        "camera.fill", "music.note", "paintbrush.fill", "sparkles",
        "star.fill", "flame.fill", "figure.walk", "bookmark.fill"
    ]

    static let availableColors: [String] = [
        "#C86D49", "#D49B35", "#2F7D6D", "#3B70A2",
        "#6D5B97", "#C25975", "#5B7553", "#4B5563"
    ]
}

// MARK: - Diary Entry

struct DiaryEntry: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var title: String
    var content: String
    var date: Date = Date()
    var updatedAt: Date = Date()
    var mood: DiaryMood = .calm
    var moodIntensity: Int = 3 // 1..5
    var weather: DiaryWeather? = .sunny
    var notebookId: UUID = Notebook.defaultLifeId
    var tags: [String] = []
    var photoFilenames: [String] = []
    var audioAttachments: [AudioAttachment] = []
    var location: DiaryLocation?
    var isFavorite: Bool = false
    var isPinned: Bool = false
    var promptUsed: String?
    // v2.0 additions (optional for seamless backward compatibility)
    var deletedAt: Date? = nil
    var unlockDate: Date? = nil

    var isDeleted: Bool {
        deletedAt != nil
    }

    var isTimeCapsule: Bool {
        unlockDate != nil
    }

    var isSealed: Bool {
        guard let unlockDate = unlockDate else { return false }
        return unlockDate > Date()
    }

    var daysUntilUnlock: Int {
        guard let unlockDate = unlockDate else { return 0 }
        let comps = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: Calendar.current.startOfDay(for: unlockDate))
        return max(0, comps.day ?? 0)
    }

    var daysUntilPermanentDelete: Int {
        guard let deletedAt = deletedAt else { return 30 }
        let expiry = Calendar.current.date(byAdding: .day, value: 30, to: deletedAt) ?? deletedAt
        let comps = Calendar.current.dateComponents([.day], from: Date(), to: expiry)
        return max(0, comps.day ?? 0)
    }

    var wordCount: Int {
        var count = 0
        var inWord = false
        for scalar in content.unicodeScalars {
            if (0x4E00...0x9FFF).contains(scalar.value) ||
               (0x3400...0x4DBF).contains(scalar.value) ||
               (0xF900...0xFAFF).contains(scalar.value) {
                count += 1
                inWord = false
            } else if CharacterSet.alphanumerics.contains(scalar) {
                if !inWord {
                    count += 1
                    inWord = true
                }
            } else {
                inWord = false
            }
        }
        return count
    }

    var readingMinutes: Int {
        max(1, Int(ceil(Double(wordCount) / 280.0)))
    }

    var previewText: String {
        if isSealed, let unlockDate = unlockDate {
            return "封存于时光胶囊中，将于 \(DiaryDateFormatter.shortFullDate(unlockDate)) 启封。"
        }
        let stripped = content
            .replacingOccurrences(of: "- [x] ", with: "☑ ")
            .replacingOccurrences(of: "- [ ] ", with: "☐ ")
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "## ", with: "")
            .replacingOccurrences(of: "# ", with: "")
            .replacingOccurrences(of: "> ", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return stripped
    }

    var displayTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        if isSealed { return "写给未来的一封信" }
        let firstLine = previewText.components(separatedBy: .newlines).first ?? ""
        return firstLine.isEmpty ? "未命名日记" : String(firstLine.prefix(24))
    }
}

// MARK: - Auto-Saved Draft

struct DiaryDraft: Codable, Equatable {
    var title: String
    var content: String
    var date: Date
    var mood: DiaryMood
    var moodIntensity: Int
    var weather: DiaryWeather?
    var notebookId: UUID
    var tags: [String]
    var location: DiaryLocation?
    var promptUsed: String?
    var unlockDate: Date?
    var updatedAt: Date = Date()

    var hasMeaningfulContent: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

// MARK: - Templates & Prompts

struct WritingTemplate: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var icon: String
    var colorHex: String
    var summary: String
    var defaultTitle: String
    var body: String
    var suggestedMood: DiaryMood
    var suggestedTags: [String]
    var isBuiltIn: Bool = false
}

struct DailyPrompt: Identifiable {
    let id: Int
    let category: String
    let question: String
    let icon: String
}

// MARK: - Preferences & Appearance

enum DiaryTheme: String, Codable, CaseIterable, Identifiable {
    case warmPaper
    case sereneForest
    case twilightIris
    case seaSalt
    case sunsetSakura
    case obsidianInk

    var id: String { rawValue }

    var name: String {
        switch self {
        case .warmPaper: return "晨曦暖纸"
        case .sereneForest: return "静谧森林"
        case .twilightIris: return "暮光鸢尾"
        case .seaSalt: return "海盐微蓝"
        case .sunsetSakura: return "落日绯樱"
        case .obsidianInk: return "极简墨黑"
        }
    }

    var subtitle: String {
        switch self {
        case .warmPaper: return "温润陶土 · 奶油信笺"
        case .sereneForest: return "苔原松绿 · 宁静自然"
        case .twilightIris: return "晚霞紫藤 · 浪漫抒情"
        case .seaSalt: return "晴空海盐 · 清爽通透"
        case .sunsetSakura: return "珊瑚绯樱 · 温柔微甜"
        case .obsidianInk: return "素净石墨 · 专注书写"
        }
    }
}

enum AppearanceMode: String, Codable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum EditorFontStyle: String, Codable, CaseIterable, Identifiable {
    case system
    case serif
    case rounded

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "默认无衬线"
        case .serif: return "文学衬线"
        case .rounded: return "温润圆体"
        }
    }

    var design: Font.Design {
        switch self {
        case .system: return .default
        case .serif: return .serif
        case .rounded: return .rounded
        }
    }
}

enum DiarySortOrder: String, Codable, CaseIterable, Identifiable {
    case newestFirst
    case oldestFirst
    case longestFirst

    var id: String { rawValue }

    var label: String {
        switch self {
        case .newestFirst: return "最新优先"
        case .oldestFirst: return "最早优先"
        case .longestFirst: return "字数最多"
        }
    }
}

enum FeedLayoutMode: String, Codable, CaseIterable, Identifiable {
    case list
    case grid

    var id: String { rawValue }

    var label: String {
        switch self {
        case .list: return "列表视图"
        case .grid: return "画报双列"
        }
    }
}

struct AppSettings: Codable, Equatable {
    var theme: DiaryTheme = .warmPaper
    var appearance: AppearanceMode = .system
    var fontStyle: EditorFontStyle = .serif
    var fontSize: Double = 16.0
    var weeklyGoalEntries: Int = 5
    var reminderEnabled: Bool = false
    var reminderHour: Int = 21
    var reminderMinute: Int = 30
    var appLockEnabled: Bool = false
    var useBiometrics: Bool = true
    var pinHash: String? = nil
    var showWordCount: Bool = true
    var userDisplayName: String = "拾光旅人"
    var sortOrder: DiarySortOrder = .newestFirst
    var hasLoadedSamples: Bool = false
    // v2.0 additions
    var hasSeenOnboarding: Bool? = false
    var feedLayout: FeedLayoutMode? = .list
    var enableHaptics: Bool? = true
}

// MARK: - Backup Archive Format

struct DiaryBackupArchive: Codable {
    var version: Int = 2
    var exportedAt: Date = Date()
    var notebooks: [Notebook]
    var entries: [DiaryEntry]
    var customTemplates: [WritingTemplate]? = nil
}
