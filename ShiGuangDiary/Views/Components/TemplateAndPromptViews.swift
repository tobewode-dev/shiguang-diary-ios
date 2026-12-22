import SwiftUI

struct TemplateGallerySheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette
    let onSelectTemplate: (WritingTemplate) -> Void

    @State private var showingNewTemplate = false
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("选择一份内置或自定义模板快速开始，让每次下笔都更从容。")
                        .font(.system(size: 14))
                        .foregroundColor(palette.secondaryText)

                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(store.allTemplates) { template in
                            Button {
                                Haptics.light(enabled: store.hapticsEnabled)
                                onSelectTemplate(template)
                                dismiss()
                            } label: {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .fill(Color(hex: template.colorHex).opacity(0.14))
                                                .frame(width: 42, height: 42)
                                            Image(systemName: template.icon)
                                                .font(.system(size: 19, weight: .semibold))
                                                .foregroundColor(Color(hex: template.colorHex))
                                        }
                                        Spacer()
                                        if !template.isBuiltIn {
                                            Text("自定义")
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundColor(palette.accent)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(palette.accent.opacity(0.12))
                                                .clipShape(Capsule())
                                        }
                                    }

                                    Text(template.name)
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(palette.primaryText)

                                    Text(template.summary)
                                        .font(.system(size: 12))
                                        .foregroundColor(palette.secondaryText)
                                        .lineSpacing(3)
                                        .multilineTextAlignment(.leading)

                                    Spacer(minLength: 4)

                                    HStack(spacing: 4) {
                                        Text(template.suggestedMood.emoji)
                                            .font(.system(size: 11))
                                        Text(template.suggestedMood.label)
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundColor(Color(hex: template.colorHex))
                                    }
                                }
                                .frame(maxWidth: .infinity, minHeight: 152, alignment: .topLeading)
                                .editorialCard(padding: 14, cornerRadius: 18)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding()
            }
            .background(AmbientBackgroundView())
            .navigationTitle("写作模板")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingNewTemplate = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(palette.accent)
                    }
                }
            }
            .sheet(isPresented: $showingNewTemplate) {
                TemplateEditorSheet(template: nil) { newTpl in
                    store.addTemplate(newTpl)
                }
            }
        }
    }
}

struct TemplateManagerView: View {
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette
    @State private var showingNew = false
    @State private var editingTemplate: WritingTemplate?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if store.customTemplates.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "doc.badge.plus")
                            .font(.system(size: 38, weight: .light))
                            .foregroundColor(palette.accent.opacity(0.65))
                        Text("还没有自定义模板")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(palette.primaryText)
                        Text("点击右上角 + 创建专属的晨间日记、健身打卡或观影笔记模板。")
                            .font(.system(size: 13))
                            .foregroundColor(palette.secondaryText)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 28)
                    }
                    .padding(.vertical, 36)
                } else {
                    ForEach(store.customTemplates) { tpl in
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color(hex: tpl.colorHex).opacity(0.14))
                                    .frame(width: 44, height: 44)
                                Image(systemName: tpl.icon)
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(Color(hex: tpl.colorHex))
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(tpl.name)
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(palette.primaryText)
                                Text(tpl.summary)
                                    .font(.system(size: 12))
                                    .foregroundColor(palette.secondaryText)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Menu {
                                Button { editingTemplate = tpl } label: {
                                    Label("编辑", systemImage: "pencil")
                                }
                                Button(role: .destructive) { store.deleteTemplate(tpl) } label: {
                                    Label("删除", systemImage: "trash")
                                }
                            } label: {
                                Image(systemName: "ellipsis")
                                    .foregroundColor(palette.secondaryText)
                                    .frame(width: 32, height: 32)
                            }
                        }
                        .editorialCard(padding: 14, cornerRadius: 18)
                        .padding(.horizontal, 16)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("内置精选模板（\(SampleData.templates.count)）")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(palette.secondaryText)
                        .padding(.horizontal, 18)

                    ForEach(SampleData.templates) { tpl in
                        HStack(spacing: 12) {
                            Image(systemName: tpl.icon)
                                .foregroundColor(Color(hex: tpl.colorHex))
                                .frame(width: 28)
                            Text(tpl.name)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(palette.primaryText)
                            Spacer()
                            Text(tpl.summary)
                                .font(.system(size: 11))
                                .foregroundColor(palette.secondaryText)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(palette.surface.opacity(0.8))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.top, 8)
            }
            .padding(.vertical, 12)
        }
        .background(AmbientBackgroundView())
        .navigationTitle("模板管理")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingNew = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(palette.accent)
                }
            }
        }
        .sheet(isPresented: $showingNew) {
            TemplateEditorSheet(template: nil) { store.addTemplate($0) }
        }
        .sheet(item: $editingTemplate) { tpl in
            TemplateEditorSheet(template: tpl) { store.updateTemplate($0) }
        }
    }
}

struct TemplateEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var palette
    let template: WritingTemplate?
    let onSave: (WritingTemplate) -> Void

    @State private var name = ""
    @State private var summary = ""
    @State private var defaultTitle = ""
    @State private var bodyText = ""
    @State private var selectedIcon = "doc.richtext.fill"
    @State private var selectedColor = "#C86D49"
    @State private var suggestedMood: DiaryMood = .calm
    @State private var tagsText = ""

    private let icons = [
        "doc.richtext.fill", "sun.max.fill", "moon.stars.fill", "heart.fill",
        "leaf.fill", "sparkles", "book.closed.fill", "figure.run",
        "cup.and.saucer.fill", "film.fill", "music.note", "airplane"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("模板信息") {
                    TextField("模板名称（如：晨间三问）", text: $name)
                    TextField("简短说明", text: $summary)
                    TextField("默认标题（选填）", text: $defaultTitle)
                    TextField("默认标签（逗号分隔）", text: $tagsText)
                }
                Section("默认心情") {
                    Picker("推荐心情", selection: $suggestedMood) {
                        ForEach(DiaryMood.allCases) { m in
                            Text("\(m.emoji) \(m.label)").tag(m)
                        }
                    }
                }
                Section("图标与颜色") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 10) {
                        ForEach(icons, id: \.self) { icon in
                            Button {
                                selectedIcon = icon
                            } label: {
                                Image(systemName: icon)
                                    .frame(width: 36, height: 36)
                                    .background(selectedIcon == icon ? Color(hex: selectedColor).opacity(0.2) : palette.surfaceElevated)
                                    .foregroundColor(selectedIcon == icon ? Color(hex: selectedColor) : palette.secondaryText)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    HStack(spacing: 12) {
                        ForEach(Notebook.availableColors, id: \.self) { hex in
                            Button { selectedColor = hex } label: {
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 26, height: 26)
                                    .overlay(Circle().stroke(Color.primary, lineWidth: selectedColor == hex ? 2 : 0).padding(-2))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Section("正文模板内容") {
                    TextEditor(text: $bodyText)
                        .frame(minHeight: 160)
                }
            }
            .navigationTitle(template == nil ? "新建模板" : "编辑模板")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let tags = tagsText
                            .replacingOccurrences(of: "，", with: ",")
                            .split(separator: ",")
                            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                            .filter { !$0.isEmpty }
                        let result = WritingTemplate(
                            id: template?.id ?? UUID(),
                            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                            icon: selectedIcon,
                            colorHex: selectedColor,
                            summary: summary.isEmpty ? "自定义写作模板" : summary,
                            defaultTitle: defaultTitle,
                            body: bodyText,
                            suggestedMood: suggestedMood,
                            suggestedTags: tags,
                            isBuiltIn: false
                        )
                        onSave(result)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let t = template {
                    name = t.name
                    summary = t.summary
                    defaultTitle = t.defaultTitle
                    bodyText = t.body
                    selectedIcon = t.icon
                    selectedColor = t.colorHex
                    suggestedMood = t.suggestedMood
                    tagsText = t.suggestedTags.joined(separator: ", ")
                }
            }
        }
    }
}

struct PromptPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var palette
    let onSelectPrompt: (DailyPrompt) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(SampleData.dailyPrompts) { prompt in
                        Button {
                            onSelectPrompt(prompt)
                            dismiss()
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(palette.accent.opacity(0.12))
                                        .frame(width: 38, height: 38)
                                    Image(systemName: prompt.icon)
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(palette.accent)
                                }
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(prompt.category)
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundColor(palette.accent)
                                    Text(prompt.question)
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundColor(palette.primaryText)
                                        .lineSpacing(4)
                                        .multilineTextAlignment(.leading)
                                }
                                Spacer()
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(palette.accent.opacity(0.7))
                            }
                            .editorialCard(padding: 14, cornerRadius: 16)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .background(AmbientBackgroundView())
            .navigationTitle("灵感提问库")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}
