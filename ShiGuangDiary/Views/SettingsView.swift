import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: DiaryStore
    @EnvironmentObject private var lockManager: AppLockManager
    @Environment(\.palette) private var palette

    @State private var showingPINSetup = false
    @State private var pinInput = ""
    @State private var showingShareSheet = false
    @State private var exportFileURL: URL?
    @State private var showingImportPicker = false
    @State private var showingClearConfirm = false
    @State private var showingOnboarding = false
    @State private var showingChangelog = false
    @State private var reminderTime: Date = Date()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("设置与偏好")
                                .font(.system(size: 26, weight: .bold, design: .serif))
                                .foregroundColor(palette.primaryText)
                            Text("打造专属于你的安静写作空间")
                                .font(.system(size: 13))
                                .foregroundColor(palette.secondaryText)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 6)

                    // Profile & Goal Card
                    VStack(spacing: 14) {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(palette.heroGradient)
                                    .frame(width: 48, height: 48)
                                Text(String(store.settings.userDisplayName.prefix(1)))
                                    .font(.system(size: 20, weight: .bold, design: .serif))
                                    .foregroundColor(palette.onAccent)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                TextField("你的昵称", text: Binding(
                                    get: { store.settings.userDisplayName },
                                    set: {
                                        store.settings.userDisplayName = $0
                                        store.saveSettings()
                                    }
                                ))
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(palette.primaryText)

                                Text("共 \(store.activeEntries.count) 篇日记 · \(store.totalWords) 字")
                                    .font(.system(size: 12))
                                    .foregroundColor(palette.secondaryText)
                            }
                        }

                        Divider()

                        Stepper(value: Binding(
                            get: { store.settings.weeklyGoalEntries },
                            set: {
                                store.settings.weeklyGoalEntries = $0
                                store.saveSettings()
                            }
                        ), in: 1...21) {
                            HStack {
                                Label("每周写作目标", systemImage: "target")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(palette.primaryText)
                                Spacer()
                                Text("\(store.settings.weeklyGoalEntries) 篇")
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundColor(palette.accent)
                            }
                        }
                    }
                    .editorialCard(padding: 16, cornerRadius: 20)
                    .padding(.horizontal, 16)

                    // Theme Swatch Picker (6 themes in v2.0)
                    VStack(alignment: .leading, spacing: 12) {
                        Text("配色主题（\(DiaryTheme.allCases.count) 套）")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(palette.primaryText)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(DiaryTheme.allCases) { theme in
                                    let preview = ThemePalette(theme: theme)
                                    let isSelected = store.settings.theme == theme
                                    Button {
                                        Haptics.light(enabled: store.hapticsEnabled)
                                        withAnimation(.spring(response: 0.35)) {
                                            store.settings.theme = theme
                                            store.saveSettings()
                                        }
                                    } label: {
                                        VStack(alignment: .leading, spacing: 8) {
                                            HStack(spacing: -6) {
                                                ForEach(Array(preview.swatchColors.enumerated()), id: \.offset) { _, color in
                                                    Circle()
                                                        .fill(color)
                                                        .frame(width: 24, height: 24)
                                                        .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                                                }
                                            }
                                            Text(theme.name)
                                                .font(.system(size: 13, weight: .bold))
                                                .foregroundColor(palette.primaryText)
                                            Text(theme.subtitle)
                                                .font(.system(size: 10))
                                                .foregroundColor(palette.secondaryText)
                                                .lineLimit(1)
                                        }
                                        .frame(width: 136, alignment: .leading)
                                        .padding(12)
                                        .background(isSelected ? palette.accent.opacity(0.12) : palette.surfaceElevated.opacity(0.6))
                                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .stroke(isSelected ? palette.accent : Color.clear, lineWidth: 1.8)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Divider()

                        HStack {
                            Text("外观模式")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(palette.primaryText)
                            Spacer()
                            Picker("外观", selection: Binding(
                                get: { store.settings.appearance },
                                set: {
                                    store.settings.appearance = $0
                                    store.saveSettings()
                                }
                            )) {
                                ForEach(AppearanceMode.allCases) { mode in
                                    Text(mode.label).tag(mode)
                                }
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 185)
                        }
                    }
                    .editorialCard(padding: 16, cornerRadius: 20)
                    .padding(.horizontal, 16)

                    // Typography & Experience
                    VStack(alignment: .leading, spacing: 12) {
                        Text("排版与体验")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(palette.primaryText)

                        Picker("字体风格", selection: Binding(
                            get: { store.settings.fontStyle },
                            set: {
                                store.settings.fontStyle = $0
                                store.saveSettings()
                            }
                        )) {
                            ForEach(EditorFontStyle.allCases) { style in
                                Text(style.label).tag(style)
                            }
                        }
                        .pickerStyle(.segmented)

                        HStack {
                            Text("正文字号")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(palette.primaryText)
                            Slider(value: Binding(
                                get: { store.settings.fontSize },
                                set: {
                                    store.settings.fontSize = $0
                                    store.saveSettings()
                                }
                            ), in: 14...22, step: 1)
                            .tint(palette.accent)
                            Text("\(Int(store.settings.fontSize))")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(palette.accent)
                                .frame(width: 24)
                        }

                        Text("预览：愿你每天都有值得被写下来的温柔时刻。")
                            .font(.system(size: store.settings.fontSize, design: store.settings.fontStyle.design))
                            .foregroundColor(palette.secondaryText)

                        Divider()

                        Toggle("卡片显示字数", isOn: Binding(
                            get: { store.settings.showWordCount },
                            set: { store.settings.showWordCount = $0; store.saveSettings() }
                        ))
                        .font(.system(size: 14, weight: .medium))
                        .tint(palette.accent)

                        Toggle("触觉震动反馈", isOn: Binding(
                            get: { store.hapticsEnabled },
                            set: { store.settings.enableHaptics = $0; store.saveSettings() }
                        ))
                        .font(.system(size: 14, weight: .medium))
                        .tint(palette.accent)
                    }
                    .editorialCard(padding: 16, cornerRadius: 20)
                    .padding(.horizontal, 16)

                    // Privacy & Reminder
                    VStack(alignment: .leading, spacing: 12) {
                        Text("隐私与提醒")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(palette.primaryText)

                        Toggle(isOn: Binding(
                            get: { store.settings.appLockEnabled },
                            set: { enabled in
                                if enabled && store.settings.pinHash == nil && !lockManager.canUseBiometrics() {
                                    showingPINSetup = true
                                } else {
                                    store.settings.appLockEnabled = enabled
                                    store.saveSettings()
                                    if enabled && store.settings.pinHash == nil {
                                        showingPINSetup = true
                                    }
                                }
                            }
                        )) {
                            Label("应用隐私锁", systemImage: "lock.shield.fill")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(palette.primaryText)
                        }
                        .tint(palette.accent)

                        if store.settings.appLockEnabled {
                            Toggle(isOn: Binding(
                                get: { store.settings.useBiometrics },
                                set: { store.settings.useBiometrics = $0; store.saveSettings() }
                            )) {
                                Label("启用 \(lockManager.biometricTypeName)", systemImage: lockManager.biometricSymbol)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(palette.primaryText)
                            }
                            .tint(palette.accent)

                            Button {
                                pinInput = ""
                                showingPINSetup = true
                            } label: {
                                HStack {
                                    Label(store.settings.pinHash == nil ? "设置 4 位数字密码" : "修改 4 位数字密码", systemImage: "key.fill")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(palette.accent)
                                    Spacer()
                                    Image(systemName: "chevron.right").font(.system(size: 12)).foregroundColor(palette.secondaryText)
                                }
                            }
                        }

                        Divider()

                        Toggle(isOn: Binding(
                            get: { store.settings.reminderEnabled },
                            set: { enabled in
                                NotificationManager.scheduleDailyReminder(
                                    enabled: enabled,
                                    hour: store.settings.reminderHour,
                                    minute: store.settings.reminderMinute
                                ) { success, error in
                                    if success {
                                        store.settings.reminderEnabled = enabled
                                        store.saveSettings()
                                        store.showToast(enabled ? "已开启每日写作提醒" : "已关闭提醒")
                                    } else {
                                        store.showToast(error ?? "无法开启通知")
                                    }
                                }
                            }
                        )) {
                            Label("每日写作提醒", systemImage: "bell.badge.fill")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(palette.primaryText)
                        }
                        .tint(palette.accent)

                        if store.settings.reminderEnabled {
                            DatePicker("提醒时间", selection: $reminderTime, displayedComponents: .hourAndMinute)
                                .font(.system(size: 14))
                                .onChange(of: reminderTime) { _, newTime in
                                    let comp = Calendar.current.dateComponents([.hour, .minute], from: newTime)
                                    store.settings.reminderHour = comp.hour ?? 21
                                    store.settings.reminderMinute = comp.minute ?? 30
                                    store.saveSettings()
                                    NotificationManager.scheduleDailyReminder(
                                        enabled: true,
                                        hour: store.settings.reminderHour,
                                        minute: store.settings.reminderMinute
                                    ) { _, _ in }
                                }
                        }
                    }
                    .editorialCard(padding: 16, cornerRadius: 20)
                    .padding(.horizontal, 16)

                    // Content & Backup
                    VStack(alignment: .leading, spacing: 12) {
                        Text("内容与数据")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(palette.primaryText)

                        NavigationLink { NotebookManagerView() } label: {
                            settingsRow(icon: "books.vertical.fill", title: "管理笔记本", trailing: "\(store.notebooks.count) 个", color: palette.accent)
                        }.buttonStyle(.plain)

                        NavigationLink { TemplateManagerView() } label: {
                            settingsRow(icon: "doc.richtext.fill", title: "管理写作模板", trailing: "\(store.allTemplates.count) 套", color: Color(hex: "#D49B35"))
                        }.buttonStyle(.plain)

                        NavigationLink { TrashView() } label: {
                            settingsRow(icon: "trash.fill", title: "回收站", trailing: "\(store.trashedEntries.count) 篇", color: Color(hex: "#64748B"))
                        }.buttonStyle(.plain)

                        Divider()

                        Button {
                            if let url = store.exportJSONBackupFile() { exportFileURL = url; showingShareSheet = true }
                        } label: {
                            settingsRow(icon: "externaldrive.badge.icloud", title: "导出 JSON 完整备份（含模板）", trailing: "", color: Color(hex: "#2F7D6D"))
                        }.buttonStyle(.plain)

                        Button { showingImportPicker = true } label: {
                            settingsRow(icon: "arrow.down.doc.fill", title: "从 JSON 备份恢复", trailing: "", color: Color(hex: "#3B70A2"))
                        }.buttonStyle(.plain)

                        Button {
                            if let url = store.exportMarkdownBundleFile() { exportFileURL = url; showingShareSheet = true }
                        } label: {
                            settingsRow(icon: "doc.plaintext.fill", title: "导出全部为 Markdown", trailing: "", color: Color(hex: "#6D5B97"))
                        }.buttonStyle(.plain)

                        Button {
                            if let url = store.exportPlainTextBundleFile() { exportFileURL = url; showingShareSheet = true }
                        } label: {
                            settingsRow(icon: "text.alignleft", title: "导出全部为纯文本 (.txt)", trailing: "", color: Color(hex: "#0EA5E9"))
                        }.buttonStyle(.plain)

                        Divider()

                        Button { showingOnboarding = true } label: {
                            settingsRow(icon: "hand.wave.fill", title: "重温欢迎引导", trailing: "", color: palette.accentSecondary)
                        }.buttonStyle(.plain)

                        Button { store.reloadSampleData() } label: {
                            settingsRow(icon: "sparkles", title: "导入示例日记", trailing: "", color: Color(hex: "#D49B35"))
                        }.buttonStyle(.plain)

                        Button { showingClearConfirm = true } label: {
                            settingsRow(icon: "trash.slash.fill", title: "清空全部日记", trailing: "", color: .red)
                        }.buttonStyle(.plain)
                    }
                    .editorialCard(padding: 16, cornerRadius: 20)
                    .padding(.horizontal, 16)

                    // App Footer
                    Button { showingChangelog = true } label: {
                        VStack(spacing: 4) {
                            Text("拾光日记 · ShiGuang Diary")
                                .font(.system(size: 13, weight: .semibold, design: .serif))
                                .foregroundColor(palette.primaryText)
                            Text("版本 2.0.0 · 点击查看本次更新内容")
                                .font(.system(size: 11))
                                .foregroundColor(palette.accent)
                        }
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 6)

                    Color.clear.frame(height: 92)
                }
            }
            .background(AmbientBackgroundView())
            .navigationBarHidden(true)
            .onAppear {
                reminderTime = Calendar.current.date(
                    bySettingHour: store.settings.reminderHour,
                    minute: store.settings.reminderMinute,
                    second: 0,
                    of: Date()
                ) ?? Date()
            }
            .sheet(isPresented: $showingShareSheet) {
                if let url = exportFileURL { ShareSheet(activityItems: [url]) }
            }
            .sheet(isPresented: $showingImportPicker) {
                JSONDocumentPicker { url in _ = store.importJSONBackup(from: url) }
            }
            .fullScreenCover(isPresented: $showingOnboarding) {
                OnboardingView { showingOnboarding = false }
            }
            .alert("拾光日记 v2.0.0 更新亮点", isPresented: $showingChangelog) {
                Button("知道了", role: .cancel) {}
            } message: {
                Text("• 新增「时光胶囊」封存写给未来的信\n• 新增「影像记忆墙」与语音碎片合集\n• 新增「拾光回顾」月度/年度故事海报\n• 新增实时中文语音转文字听写\n• 新增专注写作模式与自动草稿恢复\n• 新增 30 天回收站与自定义模板管理\n• 新增「落日绯樱」主题、画报双列布局与拍立得海报")
            }
            .alert("设置 4 位数字密码", isPresented: $showingPINSetup) {
                SecureField("请输入 4 位数字", text: $pinInput).keyboardType(.numberPad)
                Button("保存") {
                    let digits = pinInput.filter { $0.isNumber }
                    if digits.count == 4 {
                        store.settings.pinHash = AppLockManager.hashPIN(digits)
                        store.settings.appLockEnabled = true
                        store.saveSettings()
                        store.showToast("已设置隐私密码 🔒")
                    } else {
                        store.showToast("请输入恰好 4 位数字")
                    }
                }
                Button("取消", role: .cancel) {}
            }
            .alert("确认清空全部日记？", isPresented: $showingClearConfirm) {
                Button("确认清空", role: .destructive) { store.clearAllEntries() }
                Button("取消", role: .cancel) {}
            } message: {
                Text("此操作会删除所有日记、照片与语音备忘录，建议先导出备份。")
            }
        }
    }

    private func settingsRow(icon: String, title: String, trailing: String, color: Color) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(color.opacity(0.13))
                    .frame(width: 32, height: 32)
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(color)
            }
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(color == .red ? .red : palette.primaryText)
            Spacer()
            if !trailing.isEmpty {
                Text(trailing)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(palette.secondaryText)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(palette.secondaryText.opacity(0.7))
        }
        .contentShape(Rectangle())
    }
}
