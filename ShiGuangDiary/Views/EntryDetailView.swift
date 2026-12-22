import SwiftUI

struct EntryDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette
    let entryId: UUID

    @StateObject private var audioManager = AudioRecorderManager()
    @State private var showingEditor = false
    @State private var showingShareCard = false
    @State private var showingDeleteConfirm = false
    @State private var shareFileURL: URL?
    @State private var showingFileShare = false
    @State private var lightboxIndex: Int?
    @State private var showingLightbox = false

    private var entry: DiaryEntry? {
        store.entry(withId: entryId)
    }

    var body: some View {
        Group {
            if let entry = entry {
                detailContent(for: entry)
            } else {
                ContentUnavailableView("日记不存在", systemImage: "doc.questionmark")
            }
        }
        .background(palette.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { audioManager.stopPlayback() }
    }

    private func detailContent(for entry: DiaryEntry) -> some View {
        let nb = store.notebook(for: entry.notebookId)
        let loadedPhotos = entry.photoFilenames.compactMap { store.loadPhoto(filename: $0) }

        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header card
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        HStack(spacing: 5) {
                            Text(entry.mood.emoji)
                            Text(entry.mood.label)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(entry.mood.color)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(entry.mood.color.opacity(0.14))
                        .clipShape(Capsule())

                        if let weather = entry.weather {
                            HStack(spacing: 4) {
                                Image(systemName: weather.symbolName)
                                    .font(.system(size: 12))
                                    .foregroundColor(weather.tintColor)
                                Text(weather.label)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(palette.secondaryText)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(palette.surfaceElevated)
                            .clipShape(Capsule())
                        }

                        Spacer()

                        HStack(spacing: 3) {
                            ForEach(1...5, id: \.self) { level in
                                Circle()
                                    .fill(level <= entry.moodIntensity ? entry.mood.color : palette.border)
                                    .frame(width: 6, height: 6)
                            }
                        }
                    }

                    Text(entry.displayTitle)
                        .font(.system(size: 26, weight: .bold, design: store.settings.fontStyle.design))
                        .foregroundColor(palette.primaryText)
                        .lineSpacing(4)

                    HStack(spacing: 12) {
                        Text("\(DiaryDateFormatter.fullDate(entry.date)) · \(DiaryDateFormatter.timeOnly(entry.date))")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(palette.secondaryText)
                    }

                    HStack(spacing: 12) {
                        Label(nb.name, systemImage: nb.icon)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(nb.color)

                        if let loc = entry.location, !loc.name.isEmpty {
                            Label(loc.name, systemImage: "location.fill")
                                .font(.system(size: 12))
                                .foregroundColor(palette.secondaryText)
                                .lineLimit(1)
                        }

                        Spacer()

                        Text("\(entry.wordCount) 字 · 约 \(entry.readingMinutes) 分钟")
                            .font(.system(size: 11))
                            .foregroundColor(palette.secondaryText)
                    }
                }
                .editorialCard(padding: 18, cornerRadius: 22)

                // Prompt badge
                if let prompt = entry.promptUsed {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "sparkles")
                            .foregroundColor(palette.accent)
                            .font(.system(size: 13))
                            .padding(.top, 2)
                        Text(prompt)
                            .font(.system(size: 13, design: store.settings.fontStyle.design))
                            .italic()
                            .foregroundColor(palette.secondaryText)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(palette.accent.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                // Photos gallery
                if !loadedPhotos.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(Array(loadedPhotos.enumerated()), id: \.offset) { idx, image in
                                Button {
                                    lightboxIndex = idx
                                    showingLightbox = true
                                } label: {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: loadedPhotos.count == 1 ? UIScreen.main.bounds.width - 32 : 240, height: 220)
                                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Audio attachments
                if !entry.audioAttachments.isEmpty {
                    VStack(spacing: 8) {
                        ForEach(entry.audioAttachments) { audio in
                            AudioAttachmentRow(
                                manager: audioManager,
                                attachment: audio,
                                fileURL: store.audioURL(for: audio.filename)
                            )
                        }
                    }
                }

                // Body content with interactive checklist toggle
                MarkdownContentView(
                    text: entry.content,
                    fontDesign: store.settings.fontStyle.design,
                    fontSize: store.settings.fontSize
                ) { lineIndex, newChecked in
                    toggleCheckbox(in: entry, at: lineIndex, checked: newChecked)
                }
                .editorialCard(padding: 20, cornerRadius: 22)

                // Tags
                if !entry.tags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(entry.tags, id: \.self) { tag in
                                Text("#\(tag)")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(palette.accent)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(palette.accent.opacity(0.11))
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }

                // Quick action bar
                HStack(spacing: 10) {
                    actionButton(icon: "sparkles.rectangle.stack", title: "生成卡片") {
                        showingShareCard = true
                    }
                    actionButton(icon: "doc.richtext", title: "导出 PDF") {
                        if let url = store.exportPDFFile(for: entry) {
                            shareFileURL = url
                            showingFileShare = true
                        }
                    }
                    actionButton(icon: "square.and.pencil", title: "编辑") {
                        showingEditor = true
                    }
                }
                .padding(.top, 4)

                Color.clear.frame(height: 36)
            }
            .padding(16)
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    store.toggleFavorite(id: entry.id)
                } label: {
                    Image(systemName: entry.isFavorite ? "heart.fill" : "heart")
                        .foregroundColor(entry.isFavorite ? Color(hex: "#E86A5E") : palette.primaryText)
                }

                Menu {
                    Button {
                        showingEditor = true
                    } label: {
                        Label("编辑日记", systemImage: "pencil")
                    }
                    Button {
                        store.togglePin(id: entry.id)
                    } label: {
                        Label(entry.isPinned ? "取消置顶" : "置顶", systemImage: entry.isPinned ? "pin.slash" : "pin")
                    }
                    Button {
                        showingShareCard = true
                    } label: {
                        Label("生成分享海报", systemImage: "photo.artframe")
                    }
                    Button {
                        if let url = store.exportPDFFile(for: entry) {
                            shareFileURL = url
                            showingFileShare = true
                        }
                    } label: {
                        Label("导出 PDF", systemImage: "doc.fill")
                    }
                    Button {
                        let md = store.markdown(for: entry)
                        let url = FileManager.default.temporaryDirectory.appendingPathComponent("diary_\(entry.id.uuidString.prefix(8)).md")
                        try? md.data(using: .utf8)?.write(to: url)
                        shareFileURL = url
                        showingFileShare = true
                    } label: {
                        Label("导出 Markdown", systemImage: "doc.text")
                    }
                    Divider()
                    Button(role: .destructive) {
                        showingDeleteConfirm = true
                    } label: {
                        Label("删除日记", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showingEditor) {
            EntryEditorView(existingEntry: entry, initialDate: nil, initialTemplate: nil, initialPrompt: nil)
        }
        .sheet(isPresented: $showingShareCard) {
            ShareCardSheet(entry: entry)
        }
        .sheet(isPresented: $showingFileShare) {
            if let url = shareFileURL {
                ShareSheet(activityItems: [url])
            }
        }
        .fullScreenCover(isPresented: $showingLightbox) {
            if let idx = lightboxIndex {
                PhotoLightboxView(images: loadedPhotos, selectedIndex: idx)
            }
        }
        .alert("确认删除这篇日记？", isPresented: $showingDeleteConfirm) {
            Button("删除", role: .destructive) {
                store.deleteEntry(entry)
                dismiss()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("删除后正文、关联照片与语音备忘录将无法恢复。")
        }
    }

    private func actionButton(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundColor(palette.primaryText)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(palette.border.opacity(0.7), lineWidth: 0.8))
        }
        .buttonStyle(.plain)
    }

    private func toggleCheckbox(in entry: DiaryEntry, at lineIndex: Int, checked: Bool) {
        var lines = entry.content.components(separatedBy: "\n")
        guard lineIndex < lines.count else { return }
        let line = lines[lineIndex]
        if checked {
            lines[lineIndex] = line.replacingOccurrences(of: "- [ ] ", with: "- [x] ")
        } else {
            lines[lineIndex] = line
                .replacingOccurrences(of: "- [x] ", with: "- [ ] ")
                .replacingOccurrences(of: "- [X] ", with: "- [ ] ")
        }
        var updated = entry
        updated.content = lines.joined(separator: "\n")
        store.updateEntry(updated)
    }
}
