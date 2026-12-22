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
    var startAsTimeCapsule: Bool = false
    var resumeDraft: Bool = false

    @StateObject private var audioManager = AudioRecorderManager()
    @StateObject private var speechManager = SpeechDictationManager()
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

    // v2.0 states
    @State private var isTimeCapsule: Bool = false
    @State private var unlockDate: Date = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
    @State private var isFocusMode: Bool = false
    @State private var dictationBaseContent: String = ""
    @State private var draftSaveStatus: String = ""

    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var showingCamera = false
    @State private var showingTemplates = false
    @State private var showingPrompts = false
    @State private var showingMetaDrawer = false
    @State private var showingLocationAlert = false
    @State private var showingDiscardAlert = false
    @State private var hasLoaded = false

    private var draftWordCount: Int {
        DiaryEntry(title: title, content: content).wordCount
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
                        if !isFocusMode {
                            metadataHeaderStrip
                        }

                        if isTimeCapsule && !isFocusMode {
                            timeCapsuleConfigBanner
                        }

                        if let prompt = promptUsed, !isFocusMode {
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
                                Button { promptUsed = nil } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 11))
                                        .foregroundColor(palette.secondaryText)
                                }
                            }
                            .padding(12)
                            .background(palette.accent.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        // Live speech dictation banner
                        if speechManager.isListening {
                            HStack(spacing: 10) {
                                Circle().fill(Color.red).frame(width: 9, height: 9)
                                Text("正在聆听中文语音，说话即可实时转写…")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(palette.primaryText)
                                Spacer()
                                Button("停止") {
                                    speechManager.stopDictation()
                                }
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.red)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(Color.red.opacity(0.09))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        if let speechErr = speechManager.errorMessage {
                            Text(speechErr)
                                .font(.system(size: 12))
                                .foregroundColor(.red)
                        }

                        // Title field
                        TextField(isTimeCapsule ? "给未来的信起个标题…" : "给这一天起个温柔的标题…", text: $title, axis: .vertical)
                            .font(.system(size: isFocusMode ? 26 : 24, weight: .bold, design: store.settings.fontStyle.design))
                            .foregroundColor(palette.primaryText)
                            .lineLimit(1...3)

                        if !isFocusMode {
                            moodSelectorRow
                        }

                        // Body editor
                        ZStack(alignment: .topLeading) {
                            if content.isEmpty {
                                Text(isTimeCapsule ? "写下你想对未来的自己说的话…" : "此刻发生了什么？写下你的想法、画面与情绪…")
                                    .font(.system(size: store.settings.fontSize, design: store.settings.fontStyle.design))
                                    .foregroundColor(palette.secondaryText.opacity(0.55))
                                    .padding(.top, 8)
                                    .padding(.leading, 4)
                                    .allowsHitTesting(false)
                            }
                            TextEditor(text: $content)
                                .font(.system(size: store.settings.fontSize, design: store.settings.fontStyle.design))
                                .foregroundColor(palette.primaryText)
                                .lineSpacing(7)
                                .scrollContentBackground(.hidden)
                                .frame(minHeight: isFocusMode ? 420 : 210)
                        }

                        if !isFocusMode {
                            if !photoFilenames.isEmpty {
                                photoPreviewGrid
                            }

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

                            tagsEditorSection
                            extraDetailsCard
                        }
                    }
                    .padding(16)
                    .padding(.bottom, 30)
                }

                formattingToolbar
            }
            .background(AmbientBackgroundView())
            .navigationTitle(isTimeCapsule ? "封存时光胶囊" : (existingEntry == nil ? "写日记" : "编辑日记"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        if hasUnsavedContent && existingEntry != nil {
                            showingDiscardAlert = true
                        } else {
                            persistDraftIfNeeded()
                            cleanupMedia()
                            dismiss()
                        }
                    }
                }
                ToolbarItemGroup(placement: .primaryAction) {
                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            isFocusMode.toggle()
                        }
                        Haptics.light(enabled: store.hapticsEnabled)
                    } label: {
                        Image(systemName: isFocusMode ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(palette.secondaryText)
                    }

                    Button {
                        saveEntry()
                    } label: {
                        Text(isTimeCapsule ? "封存" : "保存")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(palette.accent)
                    }
                }
            }
            .onAppear(perform: populateInitialState)
            .onDisappear { cleanupMedia() }
            .onChange(of: selectedPhotoItems) { _, items in
                Task { await loadPickedPhotos(items) }
            }
            .onChange(of: title) { _, _ in persistDraftIfNeeded() }
            .onChange(of: content) { _, _ in persistDraftIfNeeded() }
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
            .alert("放弃本次修改？", isPresented: $showingDiscardAlert) {
                Button("放弃并离开", role: .destructive) {
                    cleanupMedia()
                    dismiss()
                }
                Button("继续编辑", role: .cancel) {}
            }
        }
    }

    private var timeCapsuleConfigBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("启封日期", systemImage: "seal.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Color(hex: "#C85A53"))
                Spacer()
                Button("取消封存") {
                    withAnimation { isTimeCapsule = false }
                }
                .font(.system(size: 12))
                .foregroundColor(palette.secondaryText)
            }

            HStack(spacing: 8) {
                capsulePresetButton("1个月", days: 30)
                capsulePresetButton("3个月", days: 90)
                capsulePresetButton("半年", days: 180)
                capsulePresetButton("1年", days: 365)
            }

            DatePicker(
                "自定义日期",
                selection: $unlockDate,
                in: (Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date())...,
                displayedComponents: .date
            )
            .font(.system(size: 13))
            .environment(\.locale, DiaryDateFormatter.chineseLocale)
        }
        .padding(14)
        .background(Color(hex: "#C85A53").opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color(hex: "#C85A53").opacity(0.24), lineWidth: 0.9))
    }

    private func capsulePresetButton(_ label: String, days: Int) -> some View {
        Button {
            if let target = Calendar.current.date(byAdding: .day, value: days, to: Date()) {
                unlockDate = target
            }
            Haptics.light(enabled: store.hapticsEnabled)
        } label: {
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Color(hex: "#C85A53"))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(palette.surface)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var metadataHeaderStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button { showingMetaDrawer = true } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "calendar").font(.system(size: 11, weight: .semibold))
                        Text("\(DiaryDateFormatter.shortMonthDay(date)) \(DiaryDateFormatter.timeOnly(date))")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundColor(palette.primaryText)
                    .padding(.horizontal, 11).padding(.vertical, 6)
                    .background(palette.surface).clipShape(Capsule())
                    .overlay(Capsule().stroke(palette.border.opacity(0.8), lineWidth: 0.8))
                }

                let nb = store.notebook(for: notebookId)
                Button { showingMetaDrawer = true } label: {
                    HStack(spacing: 5) {
                        Image(systemName: nb.icon).font(.system(size: 11, weight: .semibold))
                        Text(nb.name).font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundColor(nb.color)
                    .padding(.horizontal, 11).padding(.vertical, 6)
                    .background(nb.color.opacity(0.12)).clipShape(Capsule())
                }

                if let w = weather {
                    Button { showingMetaDrawer = true } label: {
                        HStack(spacing: 4) {
                            Image(systemName: w.symbolName).font(.system(size: 12)).foregroundColor(w.tintColor)
                            Text(w.label).font(.system(size: 12, weight: .medium)).foregroundColor(palette.primaryText)
                        }
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(palette.surface).clipShape(Capsule())
                        .overlay(Capsule().stroke(palette.border.opacity(0.8), lineWidth: 0.8))
                    }
                }

                Button {
                    withAnimation(.spring(response: 0.3)) { isTimeCapsule.toggle() }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "seal.fill").font(.system(size: 11))
                        Text(isTimeCapsule ? "已设胶囊" : "时光胶囊")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundColor(isTimeCapsule ? .white : Color(hex: "#C85A53"))
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(isTimeCapsule ? Color(hex: "#C85A53") : Color(hex: "#C85A53").opacity(0.11))
                    .clipShape(Capsule())
                }

                Text("\(draftWordCount) 字\(draftSaveStatus.isEmpty ? "" : " · \(draftSaveStatus)")")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(palette.secondaryText)
                    .padding(.horizontal, 6)
            }
        }
    }

    private var moodSelectorRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(DiaryMood.allCases) { item in
                    Button {
                        Haptics.light(enabled: store.hapticsEnabled)
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) { mood = item }
                    } label: {
                        HStack(spacing: 5) {
                            Text(item.emoji).font(.system(size: 14))
                            Text(item.label).font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundColor(mood == item ? .white : palette.primaryText)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(mood == item ? item.color : palette.surface)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(mood == item ? Color.clear : palette.border.opacity(0.75), lineWidth: 0.8))
                    }
                    .buttonStyle(.plain)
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
                                .resizable().scaledToFill()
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
                Image(systemName: "tag.fill").font(.system(size: 12)).foregroundColor(palette.accent)
                Text("标签").font(.system(size: 13, weight: .semibold)).foregroundColor(palette.primaryText)
            }

            if !tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(tags, id: \.self) { tag in
                            HStack(spacing: 4) {
                                Text("#\(tag)").font(.system(size: 12, weight: .medium))
                                Button { tags.removeAll { $0 == tag } } label: {
                                    Image(systemName: "xmark").font(.system(size: 9, weight: .bold))
                                }
                            }
                            .foregroundColor(palette.accent)
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .background(palette.accent.opacity(0.12))
                            .clipShape(Capsule())
                        }
                    }
                }
            }

            HStack(spacing: 8) {
                TextField("添加标签后点击回车或加号…", text: $newTagText)
                    .font(.system(size: 13))
                    .onSubmit(addTag)
                Button(action: addTag) {
                    Image(systemName: "plus.circle.fill").font(.system(size: 20)).foregroundColor(palette.accent)
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(palette.border.opacity(0.7), lineWidth: 0.8))

            let suggestions = store.allTags.filter { !tags.contains($0) }.prefix(6)
            if !suggestions.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(suggestions), id: \.self) { sug in
                            Button { tags.append(sug) } label: {
                                Text("+ \(sug)")
                                    .font(.system(size: 11))
                                    .foregroundColor(palette.secondaryText)
                                    .padding(.horizontal, 8).padding(.vertical, 4)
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
                Image(systemName: "location.fill").font(.system(size: 13)).foregroundColor(palette.accent)
                Text(location?.name ?? "未添加地点")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(location == nil ? palette.secondaryText : palette.primaryText)
                Spacer()
                if location != nil {
                    Button { location = nil } label: {
                        Image(systemName: "xmark.circle.fill").foregroundColor(palette.secondaryText)
                    }
                }
                Button {
                    locationManager.requestCurrentLocation { loc in
                        if let loc = loc { location = loc }
                        else if let err = locationManager.errorMessage { store.showToast(err) }
                    }
                } label: {
                    if locationManager.isLocating { ProgressView().scaleEffect(0.8) }
                    else { Text("定位").font(.system(size: 12, weight: .semibold)).foregroundColor(palette.accent) }
                }
                Button {
                    manualLocationInput = location?.name ?? ""
                    showingLocationAlert = true
                } label: {
                    Text("手动").font(.system(size: 12, weight: .semibold)).foregroundColor(palette.secondaryText)
                }
            }
            Divider()
            HStack {
                Text("情绪强度").font(.system(size: 13, weight: .medium)).foregroundColor(palette.primaryText)
                Slider(value: $moodIntensity, in: 1...5, step: 1).tint(mood.color)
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
                Button(action: toggleSpeechDictation) {
                    toolbarIcon(
                        speechManager.isListening ? "waveform.circle.fill" : "mic.badge.plus",
                        tint: speechManager.isListening ? .red : palette.accent
                    )
                }
                PhotosPicker(selection: $selectedPhotoItems, maxSelectionCount: 9, matching: .images) {
                    toolbarIcon("photo.on.rectangle.angled")
                }
                Button { showingCamera = true } label: { toolbarIcon("camera") }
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
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) {
            Rectangle().fill(palette.border.opacity(0.7)).frame(height: 0.7)
        }
    }

    private func toolbarIcon(_ name: String, tint: Color? = nil) -> some View {
        Image(systemName: name)
            .font(.system(size: 16, weight: .medium))
            .foregroundColor(tint ?? palette.primaryText)
            .frame(width: 36, height: 34)
            .background(palette.surfaceElevated.opacity(0.75))
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private func toolbarText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13, weight: .bold))
            .foregroundColor(palette.primaryText)
            .frame(width: 36, height: 34)
            .background(palette.surfaceElevated.opacity(0.75))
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
                        Button { notebookId = nb.id } label: {
                            HStack {
                                Image(systemName: nb.icon).foregroundColor(nb.color)
                                Text(nb.name).foregroundColor(palette.primaryText)
                                Spacer()
                                if notebookId == nb.id {
                                    Image(systemName: "checkmark").foregroundColor(palette.accent)
                                }
                            }
                        }
                    }
                }
                Section("天气") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                        ForEach(DiaryWeather.allCases) { item in
                            Button { weather = item } label: {
                                VStack(spacing: 5) {
                                    Image(systemName: item.symbolName).font(.system(size: 20)).foregroundColor(item.tintColor)
                                    Text(item.label).font(.system(size: 11, weight: .medium)).foregroundColor(palette.primaryText)
                                }
                                .frame(maxWidth: .infinity).padding(.vertical, 8)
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

    private func toggleSpeechDictation() {
        Haptics.light(enabled: store.hapticsEnabled)
        if speechManager.isListening {
            speechManager.stopDictation()
        } else {
            audioManager.stopPlayback()
            dictationBaseContent = content
            let spacer = (!dictationBaseContent.isEmpty && !dictationBaseContent.hasSuffix("\n") && !dictationBaseContent.hasSuffix(" ")) ? " " : ""
            speechManager.startDictation { transcript in
                content = dictationBaseContent + spacer + transcript
            }
        }
    }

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
            if let unlock = entry.unlockDate {
                isTimeCapsule = true
                unlockDate = unlock
            }
        } else if resumeDraft, let draft = store.savedDraft {
            title = draft.title
            content = draft.content
            date = draft.date
            mood = draft.mood
            moodIntensity = Double(draft.moodIntensity)
            weather = draft.weather
            notebookId = draft.notebookId
            tags = draft.tags
            location = draft.location
            promptUsed = draft.promptUsed
            if let unlock = draft.unlockDate {
                isTimeCapsule = true
                unlockDate = unlock
            }
            draftSaveStatus = "已恢复草稿"
        } else {
            notebookId = store.notebooks.first?.id ?? Notebook.defaultLifeId
            if let initialDate = initialDate { date = initialDate }
            if let template = initialTemplate { applyTemplate(template) }
            if let prompt = initialPrompt { promptUsed = prompt.question }
            if startAsTimeCapsule {
                isTimeCapsule = true
                if title.isEmpty { title = "写给未来的自己" }
            }
        }
    }

    private func persistDraftIfNeeded() {
        guard existingEntry == nil, hasLoaded else { return }
        let draft = DiaryDraft(
            title: title,
            content: content,
            date: date,
            mood: mood,
            moodIntensity: Int(moodIntensity),
            weather: weather,
            notebookId: notebookId,
            tags: tags,
            location: location,
            promptUsed: promptUsed,
            unlockDate: isTimeCapsule ? unlockDate : nil,
            updatedAt: Date()
        )
        if draft.hasMeaningfulContent {
            store.saveDraft(draft)
            draftSaveStatus = "草稿已保存"
        }
    }

    private func applyTemplate(_ template: WritingTemplate) {
        if title.isEmpty { title = template.defaultTitle }
        content = content.isEmpty ? template.body : content + "\n\n" + template.body
        mood = template.suggestedMood
        for t in template.suggestedTags where !tags.contains(t) { tags.append(t) }
    }

    private func insertSnippet(_ snippet: String) {
        Haptics.light(enabled: store.hapticsEnabled)
        if !content.isEmpty && !content.hasSuffix("\n") && (snippet.hasPrefix("#") || snippet.hasPrefix(">") || snippet.hasPrefix("-")) {
            content += "\n" + snippet
        } else {
            content += snippet
        }
    }

    private func addTag() {
        let cleaned = newTagText.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
        guard !cleaned.isEmpty, !tags.contains(cleaned) else { newTagText = ""; return }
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

    private func cleanupMedia() {
        speechManager.stopDictation()
        audioManager.stopPlayback()
    }

    private func saveEntry() {
        cleanupMedia()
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
            promptUsed: promptUsed,
            deletedAt: nil,
            unlockDate: isTimeCapsule ? unlockDate : nil
        )

        if existingEntry != nil {
            store.updateEntry(entry)
            Haptics.success(enabled: store.hapticsEnabled)
            store.showToast("已更新日记")
        } else {
            store.clearDraft()
            store.addEntry(entry)
        }
        dismiss()
    }
}
