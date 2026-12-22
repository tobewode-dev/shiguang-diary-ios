import SwiftUI

struct EntryDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette
    let entryId: UUID

    @StateObject private var audioManager = AudioRecorderManager()
    @State private var currentEntryId: UUID?
    @State private var showingEditor = false
    @State private var showingShareCard = false
    @State private var showingDeleteConfirm = false
    @State private var showingUnsealConfirm = false
    @State private var shareFileURL: URL?
    @State private var showingFileShare = false
    @State private var lightboxIndex: Int?
    @State private var showingLightbox = false

    private var activeId: UUID { currentEntryId ?? entryId }

    private var entry: DiaryEntry? {
        store.entry(withId: activeId)
    }

    var body: some View {
        Group {
            if let entry = entry {
                if entry.isSealed {
                    sealedEnvelopeView(for: entry)
                } else {
                    detailContent(for: entry)
                }
            } else {
                ContentUnavailableView("日记不存在", systemImage: "doc.questionmark")
            }
        }
        .background(AmbientBackgroundView())
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { audioManager.stopPlayback() }
    }

    private func sealedEnvelopeView(for entry: DiaryEntry) -> some View {
        VStack(spacing: 24) {
            Spacer()
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "#C85A53"), Color(hex: "#8F3238")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 148, height: 148)
                    .shadow(color: Color(hex: "#C85A53").opacity(0.36), radius: 22, x: 0, y: 12)
                VStack(spacing: 6) {
                    Image(systemName: "seal.fill")
                        .font(.system(size: 46))
                        .foregroundColor(Color(hex: "#FDE6C4"))
                    Text("倒计时 \(entry.daysUntilUnlock) 天")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
            }

            VStack(spacing: 10) {
                Text(entry.displayTitle)
                    .font(.system(size: 24, weight: .bold, design: .serif))
                    .foregroundColor(palette.primaryText)
                    .multilineTextAlignment(.center)
                if let unlock = entry.unlockDate {
                    Text("将于 \(DiaryDateFormatter.fullDate(unlock)) 启封")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Color(hex: "#C85A53"))
                }
                Text("写于 \(DiaryDateFormatter.shortFullDate(entry.date)) · 当时的心情是 \(entry.mood.emoji) \(entry.mood.label)")
                    .font(.system(size: 13))
                    .foregroundColor(palette.secondaryText)
            }
            .padding(.horizontal, 28)

            Button {
                showingUnsealConfirm = true
            } label: {
                Text("提前拆开信封")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color(hex: "#C85A53"))
                    .padding(.horizontal, 22)
                    .padding(.vertical, 10)
                    .background(Color(hex: "#C85A53").opacity(0.12))
                    .clipShape(Capsule())
            }
            Spacer()
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(role: .destructive) {
                    showingDeleteConfirm = true
                } label: {
                    Image(systemName: "trash").foregroundColor(.red)
                }
            }
        }
        .alert("确认提前启封？", isPresented: $showingUnsealConfirm) {
            Button("立即启封") {
                store.unsealCapsule(id: entry.id)
            }
            Button("继续等待", role: .cancel) {}
        } message: {
            Text("拆开后这封信将立即变为普通日记展示。")
        }
        .alert("移入回收站？", isPresented: $showingDeleteConfirm) {
            Button("移入回收站", role: .destructive) {
                store.moveToTrash(entry)
                dismiss()
            }
            Button("取消", role: .cancel) {}
        }
    }

    private func detailContent(for entry: DiaryEntry) -> some View {
        let nb = store.notebook(for: entry.notebookId)
        let loadedPhotos = entry.photoFilenames.compactMap { store.loadPhoto(filename: $0) }
        let neighbors = store.adjacentEntries(for: entry.id)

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

                        if entry.isTimeCapsule {
                            HStack(spacing: 3) {
                                Image(systemName: "envelope.open.fill").font(.system(size: 10))
                                Text("已启封").font(.system(size: 11, weight: .semibold))
                            }
                            .foregroundColor(Color(hex: "#C85A53"))
                            .padding(.horizontal, 8).padding(.vertical, 5)
                            .background(Color(hex: "#C85A53").opacity(0.12))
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

                    Text("\(DiaryDateFormatter.fullDate(entry.date)) · \(DiaryDateFormatter.timeOnly(entry.date))")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(palette.secondaryText)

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

                MarkdownContentView(
                    text: entry.content,
                    fontDesign: store.settings.fontStyle.design,
                    fontSize: store.settings.fontSize
                ) { lineIndex, newChecked in
                    toggleCheckbox(in: entry, at: lineIndex, checked: newChecked)
                }
                .editorialCard(padding: 20, cornerRadius: 22)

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

                // v2.0 Prev / Next entry navigation bar
                if neighbors.previous != nil || neighbors.next != nil {
                    HStack(spacing: 10) {
                        if let prev = neighbors.previous {
                            Button {
                                audioManager.stopPlayback()
                                Haptics.light(enabled: store.hapticsEnabled)
                                withAnimation(.easeInOut(duration: 0.22)) {
                                    currentEntryId = prev.id
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "chevron.left").font(.system(size: 12, weight: .bold))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("上一篇").font(.system(size: 10)).foregroundColor(palette.secondaryText)
                                        Text(prev.displayTitle).font(.system(size: 12, weight: .semibold)).lineLimit(1)
                                    }
                                    Spacer()
                                }
                                .foregroundColor(palette.primaryText)
                                .editorialCard(padding: 12, cornerRadius: 14)
                            }
                            .buttonStyle(.plain)
                        }

                        if let next = neighbors.next {
                            Button {
                                audioManager.stopPlayback()
                                Haptics.light(enabled: store.hapticsEnabled)
                                withAnimation(.easeInOut(duration: 0.22)) {
                                    currentEntryId = next.id
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text("下一篇").font(.system(size: 10)).foregroundColor(palette.secondaryText)
                                        Text(next.displayTitle).font(.system(size: 12, weight: .semibold)).lineLimit(1)
                                    }
                                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold))
                                }
                                .foregroundColor(palette.primaryText)
                                .editorialCard(padding: 12, cornerRadius: 14)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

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
                    Button { showingEditor = true } label: {
                        Label("编辑日记", systemImage: "pencil")
                    }
                    Button { store.togglePin(id: entry.id) } label: {
                        Label(entry.isPinned ? "取消置顶" : "置顶", systemImage: entry.isPinned ? "pin.slash" : "pin")
                    }
                    Button { showingShareCard = true } label: {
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
                        Label("移入回收站", systemImage: "trash")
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
        .alert("移入回收站？", isPresented: $showingDeleteConfirm) {
            Button("移入回收站", role: .destructive) {
                store.moveToTrash(entry)
                dismiss()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("日记将在回收站保留 30 天，期间可随时恢复。")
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
        Haptics.light(enabled: store.hapticsEnabled)
    }
}
