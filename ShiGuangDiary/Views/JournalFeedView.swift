import SwiftUI

struct JournalFeedView: View {
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette
    let onNewEntry: (WritingTemplate?, DailyPrompt?, Bool, Bool) -> Void
    // params: (template, prompt, isTimeCapsule, resumeDraft)

    @State private var searchText = ""
    @State private var selectedNotebookId: UUID? = nil
    @State private var selectedMood: DiaryMood? = nil
    @State private var selectedTag: String? = nil
    @State private var favoritesOnly = false
    @State private var showingPromptSheet = false
    @State private var showingTemplateSheet = false
    @State private var showingWrapped = false

    private var layoutMode: FeedLayoutMode {
        store.settings.feedLayout ?? .list
    }

    private var filteredEntries: [DiaryEntry] {
        let base = store.activeEntries.filter { entry in
            if favoritesOnly && !entry.isFavorite { return false }
            if let nbId = selectedNotebookId, entry.notebookId != nbId { return false }
            if let mood = selectedMood, entry.mood != mood { return false }
            if let tag = selectedTag, !entry.tags.contains(tag) { return false }
            let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            if !query.isEmpty {
                let hay = [
                    entry.title,
                    entry.isSealed ? "" : entry.content,
                    entry.tags.joined(separator: " "),
                    entry.location?.name ?? "",
                    entry.mood.label
                ].joined(separator: " ").lowercased()
                if !hay.contains(query.lowercased()) { return false }
            }
            return true
        }
        return store.sortedEntries(from: base)
    }

    private var hasActiveFilter: Bool {
        selectedNotebookId != nil || selectedMood != nil || selectedTag != nil || favoritesOnly || !searchText.isEmpty
    }

    private var todayPrompt: DailyPrompt {
        SampleData.promptOfTheDay()
    }

    private let gridColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    heroHeader
                        .padding(.horizontal, 16)
                        .padding(.top, 6)

                    // Auto-saved draft banner
                    if let draft = store.savedDraft, draft.hasMeaningfulContent {
                        draftRecoveryBanner(draft: draft)
                            .padding(.horizontal, 16)
                    }

                    // v2.0 Quick Feature Hub
                    quickHubRow

                    searchAndSortBar
                        .padding(.horizontal, 16)

                    filterChipsRow

                    if !hasActiveFilter {
                        if let memory = store.onThisDayEntries.first {
                            onThisDayCard(entry: memory)
                                .padding(.horizontal, 16)
                        }
                        dailyPromptCard
                            .padding(.horizontal, 16)
                    }

                    if hasActiveFilter {
                        HStack {
                            Text("筛选结果 · 共 \(filteredEntries.count) 篇")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(palette.secondaryText)
                            Spacer()
                            Button("清除筛选") {
                                withAnimation {
                                    searchText = ""
                                    selectedNotebookId = nil
                                    selectedMood = nil
                                    selectedTag = nil
                                    favoritesOnly = false
                                }
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(palette.accent)
                        }
                        .padding(.horizontal, 18)
                    }

                    if filteredEntries.isEmpty {
                        emptyStateView
                            .padding(.horizontal, 16)
                            .padding(.top, 20)
                    } else if layoutMode == .grid {
                        LazyVGrid(columns: gridColumns, spacing: 12) {
                            ForEach(filteredEntries) { entry in
                                NavigationLink {
                                    EntryDetailView(entryId: entry.id)
                                } label: {
                                    EntryGridCardView(entry: entry)
                                }
                                .buttonStyle(.plain)
                                .contextMenu { entryContextMenu(for: entry) }
                            }
                        }
                        .padding(.horizontal, 16)
                    } else {
                        ForEach(filteredEntries) { entry in
                            NavigationLink {
                                EntryDetailView(entryId: entry.id)
                            } label: {
                                EntryCardView(entry: entry)
                            }
                            .buttonStyle(.plain)
                            .padding(.horizontal, 16)
                            .contextMenu { entryContextMenu(for: entry) }
                        }
                    }

                    Color.clear.frame(height: 96)
                }
            }
            .background(AmbientBackgroundView())
            .navigationBarHidden(true)
            .sheet(isPresented: $showingPromptSheet) {
                PromptPickerSheet { prompt in
                    onNewEntry(nil, prompt, false, false)
                }
            }
            .sheet(isPresented: $showingTemplateSheet) {
                TemplateGallerySheet { template in
                    onNewEntry(template, nil, false, false)
                }
            }
            .sheet(isPresented: $showingWrapped) {
                WrappedReviewSheet()
            }
        }
    }

    @ViewBuilder
    private func entryContextMenu(for entry: DiaryEntry) -> some View {
        Button {
            store.toggleFavorite(id: entry.id)
        } label: {
            Label(entry.isFavorite ? "取消收藏" : "收藏", systemImage: entry.isFavorite ? "heart.slash" : "heart")
        }
        Button {
            store.togglePin(id: entry.id)
        } label: {
            Label(entry.isPinned ? "取消置顶" : "置顶", systemImage: entry.isPinned ? "pin.slash" : "pin")
        }
        Divider()
        Button(role: .destructive) {
            store.moveToTrash(entry)
        } label: {
            Label("移入回收站", systemImage: "trash")
        }
    }

    private func draftRecoveryBanner(draft: DiaryDraft) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(palette.accent.opacity(0.16))
                    .frame(width: 36, height: 36)
                Image(systemName: "doc.badge.clock")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(palette.accent)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("有一份未完成的草稿")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(palette.primaryText)
                Text(draft.title.isEmpty ? String(draft.content.prefix(18)) : draft.title)
                    .font(.system(size: 11))
                    .foregroundColor(palette.secondaryText)
                    .lineLimit(1)
            }
            Spacer()
            Button("继续写") {
                onNewEntry(nil, nil, false, true)
            }
            .font(.system(size: 12, weight: .bold))
            .foregroundColor(palette.onAccent)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(palette.accent)
            .clipShape(Capsule())

            Button {
                withAnimation { store.clearDraft() }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(palette.secondaryText)
            }
        }
        .editorialCard(padding: 12, cornerRadius: 16)
    }

    private var quickHubRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                NavigationLink {
                    TimeCapsuleView {
                        onNewEntry(nil, nil, true, false)
                    }
                } label: {
                    hubTile(
                        icon: "envelope.badge.shield.half.filled",
                        title: "时光胶囊",
                        badge: store.sealedCapsuleCount > 0 ? "\(store.sealedCapsuleCount)" : nil,
                        color: Color(hex: "#C85A53")
                    )
                }
                .buttonStyle(.plain)

                NavigationLink {
                    MediaGalleryView()
                } label: {
                    hubTile(
                        icon: "photo.stack.fill",
                        title: "影像墙",
                        badge: store.allPhotoItems.count > 0 ? "\(store.allPhotoItems.count)" : nil,
                        color: Color(hex: "#2F7D6D")
                    )
                }
                .buttonStyle(.plain)

                Button {
                    showingWrapped = true
                } label: {
                    hubTile(
                        icon: "sparkles.rectangle.stack.fill",
                        title: "拾光回顾",
                        badge: "新",
                        color: Color(hex: "#7158A8")
                    )
                }
                .buttonStyle(.plain)

                Button {
                    showingTemplateSheet = true
                } label: {
                    hubTile(
                        icon: "doc.richtext.fill",
                        title: "模板库",
                        badge: "\(store.allTemplates.count)",
                        color: Color(hex: "#D49B35")
                    )
                }
                .buttonStyle(.plain)

                NavigationLink {
                    TrashView()
                } label: {
                    hubTile(
                        icon: "trash",
                        title: "回收站",
                        badge: store.trashedEntries.isEmpty ? nil : "\(store.trashedEntries.count)",
                        color: Color(hex: "#64748B")
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
        }
    }

    private func hubTile(icon: String, title: String, badge: String?, color: Color) -> some View {
        HStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(color.opacity(0.14))
                    .frame(width: 30, height: 30)
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(color)
            }
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(palette.primaryText)
            if let badge = badge {
                Text(badge)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(color)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(color.opacity(0.12))
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .background(palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(palette.border.opacity(0.65), lineWidth: 0.7)
        )
        .shadow(color: Color.black.opacity(0.035), radius: 6, x: 0, y: 2)
    }

    private var heroHeader: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(DiaryDateFormatter.fullDate(Date()))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(palette.accent)
                Text("\(DiaryDateFormatter.greeting())，\(store.settings.userDisplayName)")
                    .font(.system(size: 26, weight: .bold, design: .serif))
                    .foregroundColor(palette.primaryText)
            }
            Spacer()
            HStack(spacing: 5) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Color(hex: "#F59E0B"))
                Text("\(store.currentStreak) 天")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(palette.primaryText)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(palette.surface)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(palette.border.opacity(0.7), lineWidth: 0.8))
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
        }
    }

    private var searchAndSortBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(palette.secondaryText)
                TextField("搜索标题、正文、地点或 #标签", text: $searchText)
                    .font(.system(size: 14))
                    .foregroundColor(palette.primaryText)
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(palette.secondaryText)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.border.opacity(0.7), lineWidth: 0.8))

            // Layout toggle button
            Button {
                Haptics.light(enabled: store.hapticsEnabled)
                withAnimation(.spring(response: 0.35)) {
                    store.settings.feedLayout = (layoutMode == .list) ? .grid : .list
                    store.saveSettings()
                }
            } label: {
                Image(systemName: layoutMode == .list ? "square.grid.2x2" : "list.bullet")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(palette.primaryText)
                    .frame(width: 42, height: 42)
                    .background(palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.border.opacity(0.7), lineWidth: 0.8))
            }

            Menu {
                ForEach(DiarySortOrder.allCases) { order in
                    Button {
                        store.settings.sortOrder = order
                        store.saveSettings()
                    } label: {
                        if store.settings.sortOrder == order {
                            Label(order.label, systemImage: "checkmark")
                        } else {
                            Text(order.label)
                        }
                    }
                }
                Divider()
                Button {
                    onNewEntry(nil, nil, true, false)
                } label: {
                    Label("写一封时光胶囊", systemImage: "envelope.badge.shield.half.filled")
                }
                Button {
                    showingTemplateSheet = true
                } label: {
                    Label("从模板写作", systemImage: "doc.richtext")
                }
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(palette.primaryText)
                    .frame(width: 42, height: 42)
                    .background(palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.border.opacity(0.7), lineWidth: 0.8))
            }
        }
    }

    private var filterChipsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chipButton(title: "全部", isActive: !hasActiveFilter) {
                    withAnimation {
                        selectedNotebookId = nil
                        selectedMood = nil
                        selectedTag = nil
                        favoritesOnly = false
                    }
                }

                chipButton(
                    title: "收藏",
                    icon: "heart.fill",
                    isActive: favoritesOnly,
                    tint: Color(hex: "#E86A5E")
                ) {
                    withAnimation { favoritesOnly.toggle() }
                }

                ForEach(store.notebooks) { nb in
                    chipButton(
                        title: nb.name,
                        icon: nb.icon,
                        isActive: selectedNotebookId == nb.id,
                        tint: nb.color
                    ) {
                        withAnimation {
                            selectedNotebookId = (selectedNotebookId == nb.id) ? nil : nb.id
                        }
                    }
                }

                ForEach(DiaryMood.allCases.prefix(4)) { mood in
                    chipButton(
                        title: "\(mood.emoji) \(mood.label)",
                        isActive: selectedMood == mood,
                        tint: mood.color
                    ) {
                        withAnimation {
                            selectedMood = (selectedMood == mood) ? nil : mood
                        }
                    }
                }

                ForEach(store.allTags.prefix(6), id: \.self) { tag in
                    chipButton(
                        title: "#\(tag)",
                        isActive: selectedTag == tag
                    ) {
                        withAnimation {
                            selectedTag = (selectedTag == tag) ? nil : tag
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 2)
        }
    }

    private func chipButton(title: String, icon: String? = nil, isActive: Bool, tint: Color? = nil, action: @escaping () -> Void) -> some View {
        let activeColor = tint ?? palette.accent
        return Button {
            Haptics.light(enabled: store.hapticsEnabled)
            action()
        } label: {
            HStack(spacing: 5) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 11, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundColor(isActive ? .white : palette.primaryText)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(isActive ? activeColor : palette.surface)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(isActive ? Color.clear : palette.border.opacity(0.7), lineWidth: 0.8)
            )
        }
        .buttonStyle(.plain)
    }

    private func onThisDayCard(entry: DiaryEntry) -> some View {
        NavigationLink {
            EntryDetailView(entryId: entry.id)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(palette.heroGradient)
                        .frame(width: 50, height: 50)
                    VStack(spacing: 1) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 17, weight: .semibold))
                        Text("那年今日")
                            .font(.system(size: 8, weight: .bold))
                    }
                    .foregroundColor(palette.onAccent)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(yearsAgoLabel(for: entry.date))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(palette.accent)
                    Text(entry.displayTitle)
                        .font(.system(size: 15, weight: .bold, design: store.settings.fontStyle.design))
                        .foregroundColor(palette.primaryText)
                        .lineLimit(1)
                    Text(entry.previewText)
                        .font(.system(size: 12))
                        .foregroundColor(palette.secondaryText)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(palette.secondaryText)
            }
            .editorialCard(padding: 14, cornerRadius: 18)
        }
        .buttonStyle(.plain)
    }

    private var dailyPromptCard: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 11, weight: .bold))
                    Text("今日灵感 · \(todayPrompt.category)")
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundColor(palette.accent)

                Text(todayPrompt.question)
                    .font(.system(size: 14, weight: .medium, design: store.settings.fontStyle.design))
                    .foregroundColor(palette.primaryText)
                    .lineSpacing(4)
                    .lineLimit(2)

                HStack(spacing: 12) {
                    Button {
                        onNewEntry(nil, todayPrompt, false, false)
                    } label: {
                        Text("以此开头写作")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.onAccent)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(palette.accent)
                            .clipShape(Capsule())
                    }

                    Button {
                        showingPromptSheet = true
                    } label: {
                        Text("换一个灵感")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.accent)
                    }
                }
                .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [palette.accent.opacity(0.11), palette.accentSecondary.opacity(0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(palette.accent.opacity(0.22), lineWidth: 0.9)
        )
    }

    private var emptyStateView: some View {
        VStack(spacing: 14) {
            Image(systemName: "text.book.closed")
                .font(.system(size: 42, weight: .light))
                .foregroundColor(palette.accent.opacity(0.7))
            Text(hasActiveFilter ? "没有找到符合条件的日记" : "还没有日记，写下第一篇吧")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(palette.primaryText)
            Text(hasActiveFilter ? "试试切换筛选条件或搜索其他关键词" : "无论是三言两语的心情，还是珍贵的照片与语音，都值得被温柔收藏。")
                .font(.system(size: 13))
                .foregroundColor(palette.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
            Button {
                onNewEntry(nil, nil, false, false)
            } label: {
                Label("开始记录", systemImage: "square.and.pencil")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(palette.onAccent)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(palette.accent)
                    .clipShape(Capsule())
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }

    private func yearsAgoLabel(for date: Date) -> String {
        let diff = Calendar.current.dateComponents([.year], from: date, to: Date()).year ?? 1
        return "\(max(1, diff)) 年前的今天"
    }
}
