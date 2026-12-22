import Foundation
import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - Analytics Structs

struct DailyWordStat: Identifiable {
    let id = UUID()
    let date: Date
    let wordCount: Int
    let entryCount: Int
}

struct MoodDistributionItem: Identifiable {
    let id: String
    let mood: DiaryMood
    let count: Int
}

struct MoodTrendPoint: Identifiable {
    let id = UUID()
    let date: Date
    let score: Double
    let mood: DiaryMood
}

struct HeatmapDay: Identifiable {
    let id = UUID()
    let date: Date
    let count: Int
    let isFuture: Bool
}

struct TagStat: Identifiable {
    var id: String { tag }
    let tag: String
    let count: Int
}

// MARK: - DiaryStore

@MainActor
final class DiaryStore: ObservableObject {
    @Published var entries: [DiaryEntry] = []
    @Published var notebooks: [Notebook] = Notebook.defaults
    @Published var settings: AppSettings = AppSettings()

    // Ephemeral UI status
    @Published var toastMessage: String?

    private let fm = FileManager.default
    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        e.dateEncodingStrategy = .iso8601
        return e
    }()
    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private var docsURL: URL {
        fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    private var entriesURL: URL { docsURL.appendingPathComponent("entries.json") }
    private var notebooksURL: URL { docsURL.appendingPathComponent("notebooks.json") }
    private var settingsURL: URL { docsURL.appendingPathComponent("settings.json") }
    var mediaDirURL: URL { docsURL.appendingPathComponent("Media", isDirectory: true) }
    var audioDirURL: URL { docsURL.appendingPathComponent("Audio", isDirectory: true) }

    init() {
        ensureDirectories()
        loadAll()
    }

    private func ensureDirectories() {
        try? fm.createDirectory(at: mediaDirURL, withIntermediateDirectories: true)
        try? fm.createDirectory(at: audioDirURL, withIntermediateDirectories: true)
    }

    // MARK: - Persistence

    private func loadAll() {
        if let data = try? Data(contentsOf: settingsURL),
           let decoded = try? decoder.decode(AppSettings.self, from: data) {
            settings = decoded
        }

        if let data = try? Data(contentsOf: notebooksURL),
           let decoded = try? decoder.decode([Notebook].self, from: data),
           !decoded.isEmpty {
            notebooks = decoded
        } else {
            notebooks = Notebook.defaults
            saveNotebooks()
        }

        if let data = try? Data(contentsOf: entriesURL),
           let decoded = try? decoder.decode([DiaryEntry].self, from: data) {
            entries = decoded
        } else if !settings.hasLoadedSamples {
            entries = SampleData.makeSampleEntries()
            settings.hasLoadedSamples = true
            saveEntries()
            saveSettings()
        }
    }

    func saveEntries() {
        guard let data = try? encoder.encode(entries) else { return }
        try? data.write(to: entriesURL, options: [.atomic, .completeFileProtection])
    }

    func saveNotebooks() {
        guard let data = try? encoder.encode(notebooks) else { return }
        try? data.write(to: notebooksURL, options: [.atomic, .completeFileProtection])
    }

    func saveSettings() {
        guard let data = try? encoder.encode(settings) else { return }
        try? data.write(to: settingsURL, options: [.atomic, .completeFileProtection])
    }

    func showToast(_ message: String) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            toastMessage = message
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { [weak self] in
            guard let self = self, self.toastMessage == message else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                self.toastMessage = nil
            }
        }
    }

    // MARK: - Entry CRUD

    func addEntry(_ entry: DiaryEntry) {
        var newEntry = entry
        newEntry.updatedAt = Date()
        entries.append(newEntry)
        saveEntries()
        showToast("已保存日记 ✨")
    }

    func updateEntry(_ entry: DiaryEntry) {
        guard let idx = entries.firstIndex(where: { $0.id == entry.id }) else { return }
        var updated = entry
        updated.updatedAt = Date()
        entries[idx] = updated
        saveEntries()
    }

    func deleteEntry(_ entry: DiaryEntry) {
        for filename in entry.photoFilenames {
            deletePhotoFile(filename)
        }
        for audio in entry.audioAttachments {
            deleteAudioFile(audio.filename)
        }
        entries.removeAll { $0.id == entry.id }
        saveEntries()
        showToast("已删除日记")
    }

    func toggleFavorite(id: UUID) {
        guard let idx = entries.firstIndex(where: { $0.id == id }) else { return }
        entries[idx].isFavorite.toggle()
        saveEntries()
    }

    func togglePin(id: UUID) {
        guard let idx = entries.firstIndex(where: { $0.id == id }) else { return }
        entries[idx].isPinned.toggle()
        saveEntries()
        showToast(entries[idx].isPinned ? "已置顶" : "已取消置顶")
    }

    func sortedEntries(from list: [DiaryEntry]? = nil) -> [DiaryEntry] {
        let base = list ?? entries
        return base.sorted { a, b in
            if a.isPinned != b.isPinned {
                return a.isPinned && !b.isPinned
            }
            switch settings.sortOrder {
            case .newestFirst:
                return a.date > b.date
            case .oldestFirst:
                return a.date < b.date
            case .longestFirst:
                return a.wordCount > b.wordCount
            }
        }
    }

    func entry(withId id: UUID) -> DiaryEntry? {
        entries.first { $0.id == id }
    }

    // MARK: - Notebooks CRUD

    func notebook(for id: UUID) -> Notebook {
        notebooks.first { $0.id == id } ?? notebooks.first ?? Notebook.defaults[0]
    }

    func entryCount(in notebookId: UUID) -> Int {
        entries.filter { $0.notebookId == notebookId }.count
    }

    func addNotebook(_ notebook: Notebook) {
        notebooks.append(notebook)
        saveNotebooks()
        showToast("已创建笔记本「\(notebook.name)」")
    }

    func updateNotebook(_ notebook: Notebook) {
        guard let idx = notebooks.firstIndex(where: { $0.id == notebook.id }) else { return }
        notebooks[idx] = notebook
        saveNotebooks()
    }

    func deleteNotebook(_ notebook: Notebook) {
        guard notebooks.count > 1 else {
            showToast("至少需要保留一个笔记本")
            return
        }
        notebooks.removeAll { $0.id == notebook.id }
        let fallbackId = notebooks[0].id
        for idx in entries.indices where entries[idx].notebookId == notebook.id {
            entries[idx].notebookId = fallbackId
        }
        saveNotebooks()
        saveEntries()
        showToast("已删除笔记本")
    }

    // MARK: - Media Storage (Photos & Audio)

    func savePhoto(_ image: UIImage) -> String? {
        let resized = resizeImageIfNeeded(image, maxDimension: 1600)
        guard let data = resized.jpegData(compressionQuality: 0.82) else { return nil }
        let filename = "\(UUID().uuidString).jpg"
        let url = mediaDirURL.appendingPathComponent(filename)
        do {
            try data.write(to: url, options: [.atomic, .completeFileProtection])
            return filename
        } catch {
            return nil
        }
    }

    func loadPhoto(filename: String) -> UIImage? {
        let url = mediaDirURL.appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    func deletePhotoFile(_ filename: String) {
        let url = mediaDirURL.appendingPathComponent(filename)
        try? fm.removeItem(at: url)
    }

    func audioURL(for filename: String) -> URL {
        audioDirURL.appendingPathComponent(filename)
    }

    func deleteAudioFile(_ filename: String) {
        try? fm.removeItem(at: audioURL(for: filename))
    }

    private func resizeImageIfNeeded(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > maxDimension else { return image }
        let scale = maxDimension / longest
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    // MARK: - Sample Data & Clear

    func reloadSampleData() {
        let samples = SampleData.makeSampleEntries()
        let existingTitles = Set(entries.map { $0.title })
        var added = 0
        for sample in samples where !existingTitles.contains(sample.title) {
            entries.append(sample)
            added += 1
        }
        saveEntries()
        showToast(added > 0 ? "已导入 \(added) 篇示例日记" : "示例日记已存在")
    }

    func clearAllEntries() {
        for entry in entries {
            entry.photoFilenames.forEach { deletePhotoFile($0) }
            entry.audioAttachments.forEach { deleteAudioFile($0.filename) }
        }
        entries.removeAll()
        saveEntries()
        showToast("已清空全部日记")
    }

    // MARK: - Queries & Filters

    func entries(on date: Date) -> [DiaryEntry] {
        let cal = Calendar.current
        return entries
            .filter { cal.isDate($0.date, inSameDayAs: date) }
            .sorted { $0.date > $1.date }
    }

    var onThisDayEntries: [DiaryEntry] {
        let cal = Calendar.current
        let today = cal.dateComponents([.year, .month, .day], from: Date())
        return entries.filter { entry in
            let comp = cal.dateComponents([.year, .month, .day], from: entry.date)
            return comp.month == today.month && comp.day == today.day && comp.year != today.year
        }.sorted { $0.date > $1.date }
    }

    var allTags: [String] {
        Array(Set(entries.flatMap { $0.tags })).sorted()
    }

    var tagRanking: [TagStat] {
        var counts: [String: Int] = [:]
        for tag in entries.flatMap({ $0.tags }) {
            counts[tag, default: 0] += 1
        }
        return counts
            .map { TagStat(tag: $0.key, count: $0.value) }
            .sorted { $0.count == $1.count ? $0.tag < $1.tag : $0.count > $1.count }
    }

    // MARK: - Streaks & Statistics

    var totalWords: Int {
        entries.reduce(0) { $0 + $1.wordCount }
    }

    var totalPhotos: Int {
        entries.reduce(0) { $0 + $1.photoFilenames.count }
    }

    var totalAudioCount: Int {
        entries.reduce(0) { $0 + $1.audioAttachments.count }
    }

    var favoriteCount: Int {
        entries.filter { $0.isFavorite }.count
    }

    var entriesThisWeek: Int {
        let cal = Calendar.current
        guard let weekStart = cal.dateInterval(of: .weekOfYear, for: Date())?.start else { return 0 }
        return entries.filter { $0.date >= weekStart }.count
    }

    var uniqueEntryDays: Set<Date> {
        let cal = Calendar.current
        return Set(entries.map { cal.startOfDay(for: $0.date) })
    }

    var currentStreak: Int {
        let cal = Calendar.current
        let days = uniqueEntryDays
        guard !days.isEmpty else { return 0 }
        var cursor = cal.startOfDay(for: Date())
        if !days.contains(cursor) {
            guard let yesterday = cal.date(byAdding: .day, value: -1, to: cursor),
                  days.contains(yesterday) else {
                return 0
            }
            cursor = yesterday
        }
        var streak = 0
        while days.contains(cursor) {
            streak += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prev
        }
        return streak
    }

    var longestStreak: Int {
        let cal = Calendar.current
        let sortedDays = uniqueEntryDays.sorted()
        guard !sortedDays.isEmpty else { return 0 }
        var best = 1
        var current = 1
        for idx in 1..<sortedDays.count {
            if let expected = cal.date(byAdding: .day, value: 1, to: sortedDays[idx - 1]),
               cal.isDate(expected, inSameDayAs: sortedDays[idx]) {
                current += 1
                best = max(best, current)
            } else {
                current = 1
            }
        }
        return best
    }

    var averageMoodScore: Double {
        guard !entries.isEmpty else { return 0 }
        let sum = entries.reduce(0.0) { $0 + $1.mood.score }
        return sum / Double(entries.count)
    }

    func recentDailyStats(days: Int) -> [DailyWordStat] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (0..<days).reversed().compactMap { offset -> DailyWordStat? in
            guard let date = cal.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let dayEntries = entries.filter { cal.isDate($0.date, inSameDayAs: date) }
            return DailyWordStat(
                date: date,
                wordCount: dayEntries.reduce(0) { $0 + $1.wordCount },
                entryCount: dayEntries.count
            )
        }
    }

    var moodDistribution: [MoodDistributionItem] {
        var counts: [DiaryMood: Int] = [:]
        for entry in entries {
            counts[entry.mood, default: 0] += 1
        }
        return counts
            .map { MoodDistributionItem(id: $0.key.rawValue, mood: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
    }

    func moodTrend(days: Int) -> [MoodTrendPoint] {
        let cal = Calendar.current
        guard let cutoff = cal.date(byAdding: .day, value: -days, to: Date()) else { return [] }
        return entries
            .filter { $0.date >= cutoff }
            .sorted { $0.date < $1.date }
            .map { MoodTrendPoint(date: $0.date, score: $0.mood.score, mood: $0.mood) }
    }

    func heatmapDays(weeks: Int = 12) -> [[HeatmapDay]] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let weekday = cal.component(.weekday, from: today) // 1=Sun .. 7=Sat
        let daysToEndOfWeek = 7 - weekday
        guard let lastCellDate = cal.date(byAdding: .day, value: daysToEndOfWeek, to: today) else { return [] }
        let totalCells = weeks * 7
        var countsByDay: [Date: Int] = [:]
        for entry in entries {
            let day = cal.startOfDay(for: entry.date)
            countsByDay[day, default: 0] += 1
        }

        var columns: [[HeatmapDay]] = []
        for w in 0..<weeks {
            var column: [HeatmapDay] = []
            for d in 0..<7 {
                let index = w * 7 + d
                let offset = index - (totalCells - 1)
                if let cellDate = cal.date(byAdding: .day, value: offset, to: lastCellDate) {
                    let isFuture = cellDate > today
                    column.append(HeatmapDay(
                        date: cellDate,
                        count: countsByDay[cellDate] ?? 0,
                        isFuture: isFuture
                    ))
                }
            }
            columns.append(column)
        }
        return columns
    }

    // MARK: - Export & Import

    func exportJSONBackupFile() -> URL? {
        let archive = DiaryBackupArchive(
            version: 1,
            exportedAt: Date(),
            notebooks: notebooks,
            entries: entries.sorted { $0.date > $1.date }
        )
        guard let data = try? encoder.encode(archive) else { return nil }
        let url = fm.temporaryDirectory.appendingPathComponent("ShiGuangDiary_Backup_\(Int(Date().timeIntervalSince1970)).json")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    func importJSONBackup(from url: URL) -> Bool {
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing { url.stopAccessingSecurityScopedResource() }
        }
        guard let data = try? Data(contentsOf: url),
              let archive = try? decoder.decode(DiaryBackupArchive.self, from: data) else {
            showToast("备份文件格式无法识别")
            return false
        }

        let existingNotebookIds = Set(notebooks.map { $0.id })
        for nb in archive.notebooks where !existingNotebookIds.contains(nb.id) {
            notebooks.append(nb)
        }

        let existingEntryIds = Set(entries.map { $0.id })
        var addedCount = 0
        for entry in archive.entries where !existingEntryIds.contains(entry.id) {
            entries.append(entry)
            addedCount += 1
        }
        saveNotebooks()
        saveEntries()
        showToast("已恢复 \(addedCount) 篇日记")
        return true
    }

    func markdown(for entry: DiaryEntry) -> String {
        let nb = notebook(for: entry.notebookId)
        var lines: [String] = []
        lines.append("# \(entry.displayTitle)")
        lines.append("")
        lines.append("- **日期**：\(DiaryDateFormatter.fullDate(entry.date)) \(DiaryDateFormatter.timeOnly(entry.date))")
        lines.append("- **心情**：\(entry.mood.emoji) \(entry.mood.label)（强度 \(entry.moodIntensity)/5）")
        if let weather = entry.weather {
            lines.append("- **天气**：\(weather.label)")
        }
        lines.append("- **笔记本**：\(nb.name)")
        if let loc = entry.location, !loc.name.isEmpty {
            lines.append("- **地点**：\(loc.name)")
        }
        if !entry.tags.isEmpty {
            lines.append("- **标签**：\(entry.tags.map { "#\($0)" }.joined(separator: " "))")
        }
        lines.append("")
        lines.append(entry.content)
        return lines.joined(separator: "\n")
    }

    func exportMarkdownBundleFile() -> URL? {
        let sorted = entries.sorted { $0.date > $1.date }
        let header = "# 拾光日记导出\n\n> 共 \(sorted.count) 篇日记 · 总计 \(totalWords) 字\n\n---\n\n"
        let body = sorted.map { markdown(for: $0) }.joined(separator: "\n\n---\n\n")
        let full = header + body
        let url = fm.temporaryDirectory.appendingPathComponent("ShiGuangDiary_Export.md")
        do {
            try full.data(using: .utf8)?.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    func exportPDFFile(for entry: DiaryEntry) -> URL? {
        let pageWidth: CGFloat = 595.2   // A4 points
        let pageHeight: CGFloat = 841.8
        let margin: CGFloat = 48
        let contentWidth = pageWidth - margin * 2

        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight))
        let url = fm.temporaryDirectory.appendingPathComponent("\(entry.displayTitle.prefix(20))_\(Int(entry.date.timeIntervalSince1970)).pdf")

        let data = renderer.pdfData { ctx in
            ctx.beginPage()
            var y: CGFloat = margin

            // Warm cream tint background
            UIColor(red: 0.98, green: 0.96, blue: 0.93, alpha: 1.0).setFill()
            UIRectFill(CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight))

            // Brand header
            let brandAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11, weight: .medium),
                .foregroundColor: UIColor(red: 0.78, green: 0.43, blue: 0.29, alpha: 1.0)
            ]
            "拾光日记 · SHIGUANG DIARY".draw(at: CGPoint(x: margin, y: y), withAttributes: brandAttrs)
            y += 28

            // Title
            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 24, weight: .bold),
                .foregroundColor: UIColor(red: 0.17, green: 0.13, blue: 0.11, alpha: 1.0)
            ]
            let titleStr = NSAttributedString(string: entry.displayTitle, attributes: titleAttrs)
            let titleRect = titleStr.boundingRect(with: CGSize(width: contentWidth, height: .greatestFiniteMagnitude), options: .usesLineFragmentOrigin, context: nil)
            titleStr.draw(in: CGRect(x: margin, y: y, width: contentWidth, height: titleRect.height + 4))
            y += titleRect.height + 14

            // Metadata line
            var metaParts = [
                DiaryDateFormatter.fullDate(entry.date),
                "\(entry.mood.emoji) \(entry.mood.label)"
            ]
            if let weather = entry.weather { metaParts.append(weather.label) }
            if let loc = entry.location, !loc.name.isEmpty { metaParts.append(loc.name) }
            let metaAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 12, weight: .regular),
                .foregroundColor: UIColor(red: 0.47, green: 0.40, blue: 0.36, alpha: 1.0)
            ]
            metaParts.joined(separator: "  ·  ").draw(at: CGPoint(x: margin, y: y), withAttributes: metaAttrs)
            y += 26

            // Divider
            UIColor(red: 0.88, green: 0.82, blue: 0.76, alpha: 1.0).setFill()
            UIRectFill(CGRect(x: margin, y: y, width: contentWidth, height: 1))
            y += 22

            // Body text (paginated)
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineSpacing = 7
            let bodyAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 14, weight: .regular),
                .foregroundColor: UIColor(red: 0.20, green: 0.16, blue: 0.14, alpha: 1.0),
                .paragraphStyle: paragraph
            ]
            let bodyStr = entry.content.replacingOccurrences(of: "**", with: "")
            let framesetter = bodyStr as NSString
            let lines = framesetter.components(separatedBy: "\n")
            for line in lines {
                let text = line.isEmpty ? " " : line
                let attr = NSAttributedString(string: text, attributes: bodyAttrs)
                let rect = attr.boundingRect(with: CGSize(width: contentWidth, height: .greatestFiniteMagnitude), options: .usesLineFragmentOrigin, context: nil)
                if y + rect.height > pageHeight - margin {
                    ctx.beginPage()
                    UIColor(red: 0.98, green: 0.96, blue: 0.93, alpha: 1.0).setFill()
                    UIRectFill(CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight))
                    y = margin
                }
                attr.draw(in: CGRect(x: margin, y: y, width: contentWidth, height: rect.height + 2))
                y += rect.height + 6
            }

            // Photos appended cleanly
            for filename in entry.photoFilenames {
                guard let img = loadPhoto(filename: filename) else { continue }
                let aspect = img.size.height / max(img.size.width, 1)
                let drawWidth = min(contentWidth, 420)
                let drawHeight = min(drawWidth * aspect, 300)
                if y + drawHeight + 16 > pageHeight - margin {
                    ctx.beginPage()
                    UIColor(red: 0.98, green: 0.96, blue: 0.93, alpha: 1.0).setFill()
                    UIRectFill(CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight))
                    y = margin
                }
                y += 12
                img.draw(in: CGRect(x: margin, y: y, width: drawWidth, height: drawHeight))
                y += drawHeight + 10
            }
        }

        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}
