import SwiftUI
import PhotosUI

struct EntryEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette

    let existingEntry: DiaryEntry?
    let initialDate: Date?
    let initialTemplate: WritingTemplate?
    let initialPrompt: DailyPrompt?

    @StateObject private var audioManager = AudioRecorderManager()
    @StateObject private var locationManager = LocationManager()

    @State private var entryId = UUID()
    @State private var title: String = ""
    @State private var content: String = ""
    @State private var date: Date = Date()
    @State private var mood: DiaryMood = .calm
    @State private var moodIntensity: Double = 3
    @State private var weather: DiaryWeather? = .sunny
    @State private var notebookId: UUID = Notebook.defaultLifeId
    @State private var tags: [String] = []
    @State private var newTagText: String = ""
    @State private var photoFilenames: [String] = []
    @State private var audioAttachments: [AudioAttachment] = []
    @State private var location: DiaryLocation?
    @State private var manualLocationInput: String = ""
    @State private var isFavorite: Bool = false
    @State private var isPinned: Bool = false
    @State private var promptUsed: String?

    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var showingCamera = false
    @State private var showingTemplates = false
    @State private var showingPrompts = false
    @State private var showingMetaDrawer = false
    @State private var showingLocationAlert = false
    @State private var showingDiscardAlert = false
    @State private var hasLoaded = false

    private var draftWordCount: Int {
        var temp = DiaryEntry(title: title, content: content)
        temp.content = content
        return temp.wordCount
    }

    private var hasUnsavedContent: Bool {
        if let existing = existingEntry {
            return existing.title != title || existing.content != content || existing.photoFilenames != photoFilenames
        }
        return !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
               !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
               !photoFilenames.isEmpty ||
               !audioAttachments.isEmpty
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        // Top quick status strip
                        metadataHeaderStrip

                        // Optional prompt banner
                        if let prompt = promptUsed {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(palette.accent)
                                    .padding(.top, 2)
                                Text(prompt)
                                    .font(.system(size: 13, weight: .medium, design: store.settings.fontStyle.design))
                                    .foregroundColor(palette.secondaryText)
                                    .lineSpacing(4)
                                Spacer()
                                Button {
                                    promptUsed = nil
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 11))
                                        .foregroundColor(palette.secondaryText)
                                }
                            }
                            .padding(12)
                            .background(palette.accent.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        // Title field
                        TextField("给这一天起个温柔的标题…", text: $title, axis: .vertical)
                            .font(.system(size: 24, weight: .bold, design: store.settings.fontStyle.design))
                            .foregroundColor(palette.primaryText)
                            .lineLimit(1...3)

                        // Mood selector strip
                        moodSelectorRow

                        // Body editor
                        ZStack(alignment: .topLeading) {
                            if content.isEmpty {
                                Text("此刻发生了什么？写下你的想法、画面与情绪…")
                                    .font(.system(size: store.settings.fontSize, design: store.settings.fontStyle.design))
                                    .foregroundColor(palette.secondaryText.opacity(0.55))
                                    .padding(.top, 8)
                                    .padding(.leading, 4)
                                    .allowsHitTesting(false)
                            }
                            TextEditor(text: $content)
                                .font(.system(size: store.settings.fontSize, design: store.settings.fontStyle.design))
                                .foregroundColor(palette.primaryText)
                                .lineSpacing(6)
                                .scrollContentBackground(.hidden)
                                .frame(minHeight: 210)
                        }

                        // Photos section
                        if !photoFilenames.isEmpty {
                            photoPreviewGrid
                        }

                        // Audio memos section
                        VStack(spacing: 8) {
                            ForEach(audioAttachments) { attachment in
                                AudioAttachmentRow(
                                    manager: audioManager,
                                    attachment: attachment,
                                    fileURL: store.audioURL(for: attachment.filename),
                                    onDelete: {
                                        audioManager.stopPlayback()
                                        store.deleteAudioFile(attachment.filename)
                                        audioAttachments.removeAll { $0.id == attachment.id }
                                    }
                                )
                            }
                            AudioRecorderPanel(
                                manager: audioManager,
                                audioDirectory: store.audioDirURL
                            ) { newAttachment in
                                audioAttachments.append(newAttachment)
                            }
                        }

                        // Tags section
                        tagsEditorSection

                        // Location & Notebook quick card
                        extraDetailsCard
                    }
                    .padding(16)
                    .padding(.bottom, 30)
                }

                // Bottom formatting toolbar
                formattingToolbar
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle(existingEntry == nil ? "写日记" : "编辑日记")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        if hasUnsavedContent {
                            showingDiscardAlert = true
                        } else {
                            audioManager.stopPlayback()
                            dismiss()
                        }
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        saveEntry()
                    } label: {
                        Text("保存")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(palette.accent)
                    }
                }
            }
            .onAppear(perform: populateInitialState)
            .onChange(of: selectedPhotoItems) { _, items in
                Task { await loadPickedPhotos(items) }
            }
            .sheet(isPresented: $showingCamera) {
                CameraPicker { image in
                    if let saved = store.savePhoto(image) {
                        photoFilenames.append(saved)
                    }
                }
            }
            .sheet(isPresented: $showingTemplates) {
                TemplateGallerySheet { template in
                    applyTemplate(template)
                }
            }
            .sheet(isPresented: $showingPrompts) {
                PromptPickerSheet { prompt in
                    promptUsed = prompt.question
                }
            }
            .sheet(isPresented: $showingMetaDrawer) {
                editorMetaSheet
            }
            .alert("添加地点", isPresented: $showingLocationAlert) {
                TextField("例如：西湖边 / 家里书房", text: $manualLocationInput)
                Button("确定") {
                    let trimmed = manualLocationInput.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmed.isEmpty {
                        location = DiaryLocation(name: trimmed, latitude: nil, longitude: nil)
                    }
                }
                Button("取消", role: .cancel) {}
            }
            .alert("放弃未保存的内容？", isPresented: $showingDiscardAlert) {
                Button("放弃并离开", role: .destructive) {
                    audioManager.stopPlayback()
                    dismiss()
                }
                Button("继续写作", role: .cancel) {}
            }
        }
    }

    private var metadataHeaderStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    showingMetaDrawer = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "calendar")
                            .font(.system(size: 11, weight: .semibold))
                        Text("\(DiaryDateFormatter.shortMonthDay(date)) \(DiaryDateFormatter.timeOnly(date))")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundColor(palette.primaryText)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(palette.surface)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(palette.border.opacity(0.8), lineWidth: 0.8))
                }

                let nb = store.notebook(for: notebookId)
                Button {
                    showingMetaDrawer = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: nb.icon)
                            .font(.system(size: 11, weight: .semibold))
                        Text(nb.name)
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundColor(nb.color)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(nb.color.opacity(0.12))
                    .clipShape(Capsule())
                }

                if let w = weather {
                    Button {
                        showingMetaDrawer = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: w.symbolName)
                                .font(.system(size: 12))
                                .foregroundColor(w.tintColor)
                            Text(w.label)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(palette.primaryText)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(palette.surface)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(palette.border.opacity(0.8), lineWidth: 0.8))
                    }
                }

                HStack(spacing: 4) {
                    Text("\(draftWordCount) 字")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(palette.secondaryText)
                }
                .padding(.horizontal, 8)
            }
        }
    }

    private var moodSelectorRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(DiaryMood.allCases) { item in
                        Button {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                                mood = item
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Text(item.emoji)
                                    .font(.system(size: 14))
                                Text(item.label)
                                    .font(.system(size: 12, weight: .semibold))
                            }
                            .foregroundColor(mood == item ? .white : palette.primaryText)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(mood == item ? item.color : palette.surface)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule()
                                    .stroke(mood == item ? Color.clear : palette.border.opacity(0.75), lineWidth: 0.8)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var photoPreviewGrid: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(photoFilenames, id: \.self) { filename in
                    if let img = store.loadPhoto(filename: filename) {
                        ZStack(alignment: .topTrailing) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 112, height: 112)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                            Button {
                                store.deletePhotoFile(filename)
                                photoFilenames.removeAll { $0 == filename }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(.white)
                                    .shadow(radius: 3)
                            }
                            .padding(5)
                        }
                    }
                }
            }
        }
    }

    private var tagsEditorSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "tag.fill")
                    .font(.system(size: 12))
                    .foregroundColor(palette.accent)
                Text("标签")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(palette.primaryText)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(tags, id: \.self) { tag in
                        HStack(spacing: 4) {
                            Text("#\(tag)")
                                .font(.system(size: 12, weight: .medium))
                            Button {
                                tags.removeAll { $0 == tag }
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 9, weight: .bold))
                            }
                        }
                        .foregroundColor(palette.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(palette.accent.opacity(0.12))
                        .clipShape(Capsule())
                    }
                }
            }

            HStack(spacing: 8) {
                TextField("添加标签后点击回车或加号…", text: $newTagText)
                    .font(.system(size: 13))
                    .onSubmit(addTag)
                Button(action: addTag) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(palette.accent)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(palette.border.opacity(0.7), lineWidth: 0.8))

            // Quick suggestions from existing tags
            let suggestions = store.allTags.filter { !tags.contains($0) }.prefix(6)
            if !suggestions.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(suggestions), id: \.self) { sug in
                            Button {
                                tags.append(sug)
                            } label: {
                                Text("+ \(sug)")
                                    .font(.system(size: 11))
                                    .foregroundColor(palette.secondaryText)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(palette.surfaceElevated)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
            }
        }
    }

    private var extraDetailsCard: some View {
        VStack(spacing: 10) {
            HStack {
                Image(systemName: "location.fill")
                    .font(.system(size: 13))
                    .foregroundColor(palette.accent)
                Text(location?.name ?? "未添加地点")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(location == nil ? palette.secondaryText : palette.primaryText)
                Spacer()
                if location != nil {
                    Button {
                        location = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(palette.secondaryText)
                    }
                }
                Button {
                    locationManager.requestCurrentLocation { loc in
                        if let loc = loc {
                            location = loc
                        } else if let err = locationManager.errorMessage {
                            store.showToast(err)
                        }
                    }
                } label: {
                    if locationManager.isLocating {
                        ProgressView().scaleEffect(0.8)
                    } else {
                        Text("定位")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.accent)
                    }
                }
                Button {
                    manualLocationInput = location?.name ?? ""
                    showingLocationAlert = true
                } label: {
                    Text("手动")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(palette.secondaryText)
                }
            }
            Divider()
            HStack {
                Text("情绪强度")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(palette.primaryText)
                Slider(value: $moodIntensity, in: 1...5, step: 1)
                    .tint(mood.color)
                Text("\(Int(moodIntensity))/5")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(mood.color)
                    .frame(width: 30)
            }
        }
        .editorialCard(padding: 14, cornerRadius: 16)
    }

    private var formattingToolbar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                PhotosPicker(selection: $selectedPhotoItems, maxSelectionCount: 9, matching: .images) {
                    toolbarIcon("photo.on.rectangle.angled")
                }
                Button { showingCamera = true } label: {
                    toolbarIcon("camera")
                }
                Divider().frame(height: 20).padding(.horizontal, 2)
                Button { insertSnippet("## ") } label: { toolbarText("H2") }
                Button { insertSnippet("**重点**") } label: { toolbarIcon("bold") }
                Button { insertSnippet("> ") } label: { toolbarIcon("text.quote") }
                Button { insertSnippet("- [ ] ") } label: { toolbarIcon("checklist") }
                Button { insertSnippet("- ") } label: { toolbarIcon("list.bullet") }
                Button { insertSnippet("\n---\n") } label: { toolbarIcon("minus") }
                Button { insertSnippet("[\(DiaryDateFormatter.timeOnly(Date()))] ") } label: { toolbarIcon("clock") }
                Divider().frame(height: 20).padding(.horizontal, 2)
                Button { showingTemplates = true } label: { toolbarIcon("doc.richtext") }
                Button { showingPrompts = true } label: { toolbarIcon("sparkles") }
                Button { hideKeyboard() } label: { toolbarIcon("keyboard.chevron.compact.down") }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .background(palette.surface)
        .overlay(alignment: .top) {
            Rectangle().fill(palette.border.opacity(0.7)).frame(height: 0.7)
        }
    }

    private func toolbarIcon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 16, weight: .medium))
            .foregroundColor(palette.primaryText)
            .frame(width: 36, height: 34)
            .background(palette.surfaceElevated.opacity(0.7))
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private func toolbarText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13, weight: .bold))
            .foregroundColor(palette.primaryText)
            .frame(width: 36, height: 34)
            .background(palette.surfaceElevated.opacity(0.7))
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private var editorMetaSheet: some View {
        NavigationStack {
            Form {
                Section("时间") {
                    DatePicker("记录日期", selection: $date)
                        .environment(\.locale, DiaryDateFormatter.chineseLocale)
                }
                Section("所属笔记本") {
                    ForEach(store.notebooks) { nb in
                        Button {
                            notebookId = nb.id
                        } label: {
                            HStack {
                                Image(systemName: nb.icon)
                                    .foregroundColor(nb.color)
                                Text(nb.name)
                                    .foregroundColor(palette.primaryText)
                                Spacer()
                                if notebookId == nb.id {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(palette.accent)
                                }
                            }
                        }
                    }
                }
                Section("天气") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                        ForEach(DiaryWeather.allCases) { item in
                            Button {
                                weather = item
                            } label: {
                                VStack(spacing: 5) {
                                    Image(systemName: item.symbolName)
                                        .font(.system(size: 20))
                                        .foregroundColor(item.tintColor)
                                    Text(item.label)
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundColor(palette.primaryText)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(weather == item ? palette.accent.opacity(0.14) : palette.surfaceElevated.opacity(0.6))
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
                Section("标记") {
                    Toggle("收藏这篇日记", isOn: $isFavorite)
                    Toggle("置顶到列表顶部", isOn: $isPinned)
                }
            }
            .navigationTitle("日记属性")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { showingMetaDrawer = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    // MARK: - Actions

    private func populateInitialState() {
        guard !hasLoaded else { return }
        hasLoaded = true

        if let entry = existingEntry {
            entryId = entry.id
            title = entry.title
            content = entry.content
            date = entry.date
            mood = entry.mood
            moodIntensity = Double(entry.moodIntensity)
            weather = entry.weather
            notebookId = entry.notebookId
            tags = entry.tags
            photoFilenames = entry.photoFilenames
            audioAttachments = entry.audioAttachments
            location = entry.location
            isFavorite = entry.isFavorite
            isPinned = entry.isPinned
            promptUsed = entry.promptUsed
        } else {
            notebookId = store.notebooks.first?.id ?? Notebook.defaultLifeId
            if let initialDate = initialDate {
                date = initialDate
            }
            if let template = initialTemplate {
                applyTemplate(template)
            }
            if let prompt = initialPrompt {
                promptUsed = prompt.question
            }
        }
    }

    private func applyTemplate(_ template: WritingTemplate) {
        if title.isEmpty { title = template.defaultTitle }
        if content.isEmpty {
            content = template.body
        } else {
            content += "\n\n" + template.body
        }
        mood = template.suggestedMood
        for t in template.suggestedTags where !tags.contains(t) {
            tags.append(t)
        }
    }

    private func insertSnippet(_ snippet: String) {
        if !content.isEmpty && !content.hasSuffix("\n") && (snippet.hasPrefix("#") || snippet.hasPrefix(">") || snippet.hasPrefix("-")) {
            content += "\n" + snippet
        } else {
            content += snippet
        }
    }

    private func addTag() {
        let cleaned = newTagText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
        guard !cleaned.isEmpty, !tags.contains(cleaned) else {
            newTagText = ""
            return
        }
        tags.append(cleaned)
        newTagText = ""
    }

    private func loadPickedPhotos(_ items: [PhotosPickerItem]) async {
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self),
               let img = UIImage(data: data),
               let filename = store.savePhoto(img) {
                photoFilenames.append(filename)
            }
        }
        selectedPhotoItems.removeAll()
    }

    private func saveEntry() {
        audioManager.stopPlayback()
        if audioManager.isRecording, let savedAudio = audioManager.stopRecording() {
            audioAttachments.append(savedAudio)
        }

        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty || !trimmedContent.isEmpty || !photoFilenames.isEmpty || !audioAttachments.isEmpty else {
            store.showToast("请先写点内容再保存哦")
            return
        }

        let entry = DiaryEntry(
            id: entryId,
            title: trimmedTitle,
            content: content,
            date: date,
            updatedAt: Date(),
            mood: mood,
            moodIntensity: Int(moodIntensity),
            weather: weather,
            notebookId: notebookId,
            tags: tags,
            photoFilenames: photoFilenames,
            audioAttachments: audioAttachments,
            location: location,
            isFavorite: isFavorite,
            isPinned: isPinned,
            promptUsed: promptUsed
        )

        if existingEntry != nil {
            store.updateEntry(entry)
            store.showToast("已更新日记")
        } else {
            store.addEntry(entry)
        }
        dismiss()
    }
}
