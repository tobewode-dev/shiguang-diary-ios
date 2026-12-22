import SwiftUI

struct NotebookManagerView: View {
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette
    @State private var editingNotebook: Notebook?
    @State private var showingNewSheet = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(store.notebooks) { nb in
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(nb.color.opacity(0.15))
                                .frame(width: 48, height: 48)
                            Image(systemName: nb.icon)
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(nb.color)
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text(nb.name)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(palette.primaryText)
                            Text(nb.subtitle.isEmpty ? "共 \(store.entryCount(in: nb.id)) 篇日记" : nb.subtitle)
                                .font(.system(size: 12))
                                .foregroundColor(palette.secondaryText)
                                .lineLimit(1)
                        }

                        Spacer()

                        Text("\(store.entryCount(in: nb.id))")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(nb.color)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(nb.color.opacity(0.12))
                            .clipShape(Capsule())

                        Menu {
                            Button {
                                editingNotebook = nb
                            } label: {
                                Label("编辑", systemImage: "pencil")
                            }
                            if store.notebooks.count > 1 {
                                Button(role: .destructive) {
                                    store.deleteNotebook(nb)
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(palette.secondaryText)
                                .frame(width: 32, height: 32)
                        }
                    }
                    .editorialCard(padding: 14, cornerRadius: 18)
                }
            }
            .padding()
        }
        .background(palette.background.ignoresSafeArea())
        .navigationTitle("笔记本管理")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingNewSheet = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(palette.accent)
                }
            }
        }
        .sheet(isPresented: $showingNewSheet) {
            NotebookEditorSheet(notebook: nil) { newNb in
                store.addNotebook(newNb)
            }
        }
        .sheet(item: $editingNotebook) { nb in
            NotebookEditorSheet(notebook: nb) { updated in
                store.updateNotebook(updated)
            }
        }
    }
}

struct NotebookEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var palette
    let notebook: Notebook?
    let onSave: (Notebook) -> Void

    @State private var name: String = ""
    @State private var subtitle: String = ""
    @State private var selectedIcon: String = "book.closed.fill"
    @State private var selectedColor: String = "#C86D49"

    var body: some View {
        NavigationStack {
            Form {
                Section("基本信息") {
                    TextField("笔记本名称", text: $name)
                    TextField("一句简介（选填）", text: $subtitle)
                }

                Section("图标") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                        ForEach(Notebook.availableIcons, id: \.self) { icon in
                            Button {
                                selectedIcon = icon
                            } label: {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(selectedIcon == icon ? Color(hex: selectedColor).opacity(0.2) : palette.surfaceElevated)
                                        .frame(height: 44)
                                    Image(systemName: icon)
                                        .font(.system(size: 18))
                                        .foregroundColor(selectedIcon == icon ? Color(hex: selectedColor) : palette.secondaryText)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("主题色") {
                    HStack(spacing: 12) {
                        ForEach(Notebook.availableColors, id: \.self) { hex in
                            Button {
                                selectedColor = hex
                            } label: {
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 30, height: 30)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.primary, lineWidth: selectedColor == hex ? 2.5 : 0)
                                            .padding(-3)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle(notebook == nil ? "新建笔记本" : "编辑笔记本")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        var result = notebook ?? Notebook(name: trimmed, icon: selectedIcon, colorHex: selectedColor, subtitle: subtitle)
                        result.name = trimmed
                        result.subtitle = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
                        result.icon = selectedIcon
                        result.colorHex = selectedColor
                        onSave(result)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let nb = notebook {
                    name = nb.name
                    subtitle = nb.subtitle
                    selectedIcon = nb.icon
                    selectedColor = nb.colorHex
                }
            }
        }
    }
}
