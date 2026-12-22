import SwiftUI

struct JournalFeedView: View {
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette
    let onNewEntry: (WritingTemplate?, DailyPrompt?) -> Void

    @State private var searchText = ""
    @State private var selectedNotebookId: UUID? = nil
    @State private var selectedMood: DiaryMood? = nil
    @State private var selectedTag: String? = nil
    @State private var favoritesOnly = false
    @State private var showingPromptSheet = false
    @State private var showingTemplateSheet = false

    private var filteredEntries: [DiaryEntry] {
        let base = store.entries.filter { entry in
            if favoritesOnly && !entry.isFavorite { return false }
            if let nbId = selectedNotebookId, entry.notebookId != nbId { return false }
            if let mood = selectedMood, entry.mood != mood { return false }
            if let tag = selectedTag, !entry.tags.contains(tag) { return false }
            let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            if !query.isEmpty {
                let hay = [
                    entry.title,
                    entry.content,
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

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    heroHeader
                        .padding(.horizontal, 16)
                        .padding(.top, 6)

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

                    // Active filter indicator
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
                            .padding(.top, 24)
                    } else {
                        ForEach(filteredEntries) { entry in
                            NavigationLink {
                                EntryDetailView(entryId: entry.id)
                            } label: {
                                EntryCardView(entry: entry)
                            }
                            .buttonStyle(.plain)
                            .padding(.horizontal, 16)
                            .contextMenu {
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
                                    store.deleteEntry(entry)
                                } label: {
                                    Label("删除日记", systemImage: "trash")
                                }
                            }
                        }
                    }

                    // Bottom spacing for floating tab bar
                    Color.clear.frame(height: 92)
                }
            }
            .background(palette.background.ignoresSafeArea())
            .navigationBarHidden(true)
            .sheet(isPresented: $showingPromptSheet) {
                PromptPickerSheet { prompt in
                    onNewEntry(nil, prompt)
                }
            }
            .sheet(isPresented: $showingTemplateSheet) {
                TemplateGallerySheet { template in
                    onNewEntry(template, nil)
                }
            }
        }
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
            // Streak pill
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
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(palette.secondaryText)
                TextField("搜索标题、正文、地点或 #标签", text: $searchText)
                    .font(.system(size: 14))
                    .foregroundColor(palette.primaryText)
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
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
        return Button(action: action) {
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
                        onNewEntry(nil, todayPrompt)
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

                    Button {
                        showingTemplateSheet = true
                    } label: {
                        Text("模板库")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.secondaryText)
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
                onNewEntry(nil, nil)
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
