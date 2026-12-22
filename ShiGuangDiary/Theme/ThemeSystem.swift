import SwiftUI
import UIKit

// MARK: - Hex Color Support

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch cleaned.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 200, 109, 73)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }

    init(light: String, dark: String) {
        self.init(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
            var int: UInt64 = 0
            Scanner(string: cleaned).scanHexInt64(&int)
            let r = CGFloat((int >> 16) & 0xFF) / 255.0
            let g = CGFloat((int >> 8) & 0xFF) / 255.0
            let b = CGFloat(int & 0xFF) / 255.0
            return UIColor(red: r, green: g, blue: b, alpha: 1.0)
        })
    }
}

// MARK: - Theme Palette

struct ThemePalette {
    let theme: DiaryTheme

    var accent: Color {
        switch theme {
        case .warmPaper: return Color(light: "#C86D49", dark: "#E6916E")
        case .sereneForest: return Color(light: "#2F7D6D", dark: "#58B39F")
        case .twilightIris: return Color(light: "#7158A8", dark: "#A992E2")
        case .seaSalt: return Color(light: "#2D72A4", dark: "#63A9DC")
        case .obsidianInk: return Color(light: "#2B2D33", dark: "#E4E6EB")
        }
    }

    var accentSecondary: Color {
        switch theme {
        case .warmPaper: return Color(light: "#E4A86B", dark: "#C88B53")
        case .sereneForest: return Color(light: "#8CB89A", dark: "#4A826F")
        case .twilightIris: return Color(light: "#C78FA6", dark: "#A56E8C")
        case .seaSalt: return Color(light: "#75B4CE", dark: "#4689A8")
        case .obsidianInk: return Color(light: "#6E737D", dark: "#8C919B")
        }
    }

    var background: Color {
        switch theme {
        case .warmPaper: return Color(light: "#F8F3EC", dark: "#171412")
        case .sereneForest: return Color(light: "#F2F6F2", dark: "#111715")
        case .twilightIris: return Color(light: "#F5F2F9", dark: "#16131D")
        case .seaSalt: return Color(light: "#F2F6FA", dark: "#10161D")
        case .obsidianInk: return Color(light: "#F6F6F7", dark: "#0D0E10")
        }
    }

    var surface: Color {
        switch theme {
        case .warmPaper: return Color(light: "#FFFDF9", dark: "#221D19")
        case .sereneForest: return Color(light: "#FFFFFF", dark: "#1A231F")
        case .twilightIris: return Color(light: "#FFFFFF", dark: "#211C2B")
        case .seaSalt: return Color(light: "#FFFFFF", dark: "#18222C")
        case .obsidianInk: return Color(light: "#FFFFFF", dark: "#17191D")
        }
    }

    var surfaceElevated: Color {
        switch theme {
        case .warmPaper: return Color(light: "#F3EAE0", dark: "#2C2520")
        case .sereneForest: return Color(light: "#E6EFE8", dark: "#222E29")
        case .twilightIris: return Color(light: "#ECE6F4", dark: "#2B2438")
        case .seaSalt: return Color(light: "#E5EEF6", dark: "#202D3A")
        case .obsidianInk: return Color(light: "#ECEDEF", dark: "#22252B")
        }
    }

    var primaryText: Color {
        switch theme {
        case .warmPaper: return Color(light: "#2B211B", dark: "#F5ECE2")
        case .sereneForest: return Color(light: "#1B2923", dark: "#E6F0EB")
        case .twilightIris: return Color(light: "#261E35", dark: "#F0EBF8")
        case .seaSalt: return Color(light: "#1A2836", dark: "#E8F0F7")
        case .obsidianInk: return Color(light: "#141619", dark: "#F2F3F5")
        }
    }

    var secondaryText: Color {
        switch theme {
        case .warmPaper: return Color(light: "#78675B", dark: "#B09F92")
        case .sereneForest: return Color(light: "#5A7066", dark: "#96ACA1")
        case .twilightIris: return Color(light: "#6E6182", dark: "#ABA0BC")
        case .seaSalt: return Color(light: "#596E82", dark: "#95AABF")
        case .obsidianInk: return Color(light: "#646973", dark: "#999FA9")
        }
    }

    var border: Color {
        switch theme {
        case .warmPaper: return Color(light: "#E7DBD0", dark: "#362E28")
        case .sereneForest: return Color(light: "#D7E4DA", dark: "#293831")
        case .twilightIris: return Color(light: "#E1D9ED", dark: "#352C44")
        case .seaSalt: return Color(light: "#D7E3EE", dark: "#273747")
        case .obsidianInk: return Color(light: "#E1E3E6", dark: "#2A2E35")
        }
    }

    var heroGradient: LinearGradient {
        LinearGradient(
            colors: [accent, accentSecondary],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var swatchColors: [Color] {
        switch theme {
        case .warmPaper: return [Color(hex: "#C86D49"), Color(hex: "#E4A86B"), Color(hex: "#F8F3EC")]
        case .sereneForest: return [Color(hex: "#2F7D6D"), Color(hex: "#8CB89A"), Color(hex: "#F2F6F2")]
        case .twilightIris: return [Color(hex: "#7158A8"), Color(hex: "#C78FA6"), Color(hex: "#F5F2F9")]
        case .seaSalt: return [Color(hex: "#2D72A4"), Color(hex: "#75B4CE"), Color(hex: "#F2F6FA")]
        case .obsidianInk: return [Color(hex: "#2B2D33"), Color(hex: "#6E737D"), Color(hex: "#E5E7EB")]
        }
    }

    /// Foreground text color suitable when placed directly on `accent`
    var onAccent: Color {
        theme == .obsidianInk ? Color(light: "#FFFFFF", dark: "#111214") : .white
    }
}

// MARK: - Environment Injection

private struct ThemePaletteKey: EnvironmentKey {
    static let defaultValue = ThemePalette(theme: .warmPaper)
}

extension EnvironmentValues {
    var palette: ThemePalette {
        get { self[ThemePaletteKey.self] }
        set { self[ThemePaletteKey.self] = newValue }
    }
}

// MARK: - Reusable Card & Shadow Modifiers

struct EditorialCardModifier: ViewModifier {
    @Environment(\.palette) private var palette
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = 20

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(palette.border.opacity(0.65), lineWidth: 0.8)
            )
            .shadow(color: Color.black.opacity(0.045), radius: 12, x: 0, y: 5)
    }
}

extension View {
    func editorialCard(padding: CGFloat = 16, cornerRadius: CGFloat = 20) -> some View {
        modifier(EditorialCardModifier(padding: padding, cornerRadius: cornerRadius))
    }

    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

// MARK: - Date Formatting Helpers

enum DiaryDateFormatter {
    static let chineseLocale = Locale(identifier: "zh_Hans_CN")

    static func fullDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = chineseLocale
        f.dateFormat = "yyyy年M月d日 EEEE"
        return f.string(from: date)
    }

    static func monthTitle(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = chineseLocale
        f.dateFormat = "yyyy年M月"
        return f.string(from: date)
    }

    static func shortMonthDay(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = chineseLocale
        f.dateFormat = "M月d日"
        return f.string(from: date)
    }

    static func dayNumber(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = chineseLocale
        f.dateFormat = "dd"
        return f.string(from: date)
    }

    static func weekdayShort(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = chineseLocale
        f.dateFormat = "EEE"
        return f.string(from: date)
    }

    static func timeOnly(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = chineseLocale
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    static func relativeSectionTitle(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "今天" }
        if cal.isDateInYesterday(date) { return "昨天" }
        let f = DateFormatter()
        f.locale = chineseLocale
        if cal.isDate(date, equalTo: Date(), toGranularity: .year) {
            f.dateFormat = "M月"
        } else {
            f.dateFormat = "yyyy年M月"
        }
        return f.string(from: date)
    }

    static func greeting(for date: Date = Date()) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 5..<11: return "早安"
        case 11..<13: return "午安"
        case 13..<18: return "下午好"
        case 18..<23: return "晚上好"
        default: return "夜深了"
        }
    }

    static func formatDuration(_ duration: TimeInterval) -> String {
        let total = max(0, Int(duration.rounded()))
        let m = total / 60
        let s = total % 60
        return String(format: "%d:%02d", m, s)
    }
}
