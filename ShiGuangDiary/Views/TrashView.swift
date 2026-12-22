import SwiftUI

struct TrashView: View {
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette
    @State private var showingEmptyConfirm = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if store.trashedEntries.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "trash.slash")
                            .font(.system(size: 42, weight: .light))
                            .foregroundColor(palette.accent.opacity(0.6))
                        Text("回收站是空的")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(palette.primaryText)
                        Text("删除的日记会在此保留 30 天，方便随时找回。")
                            .font(.system(size: 13))
                            .foregroundColor(palette.secondaryText)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 72)
                } else {
                    Text("以下内容将在删除 30 天后自动彻底清除。")
                        .font(.system(size: 12))
                        .foregroundColor(palette.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 18)

                    ForEach(store.trashedEntries) { entry in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(entry.mood.emoji)
                                Text(entry.displayTitle)
                                    .font(.system(size: 16, weight: .bold, design: store.settings.fontStyle.design))
                                    .foregroundColor(palette.primaryText)
                                    .lineLimit(1)
                                Spacer()
                                Text("剩 \(entry.daysUntilPermanentDelete) 天")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(.orange)
                            }
                            Text(entry.previewText)
                                .font(.system(size: 13))
                                .foregroundColor(palette.secondaryText)
                                .lineLimit(2)

                            HStack(spacing: 10) {
                                Button {
                                    store.restoreFromTrash(entry)
                                } label: {
                                    Label("恢复", systemImage: "arrow.uturn.backward")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(palette.accent)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 7)
                                        .background(palette.accent.opacity(0.12))
                                        .clipShape(Capsule())
                                }

                                Button(role: .destructive) {
                                    store.permanentlyDelete(entry)
                                } label: {
                                    Label("彻底删除", systemImage: "trash")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(.red)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 7)
                                        .background(Color.red.opacity(0.1))
                                        .clipShape(Capsule())
                                }
                                Spacer()
                            }
                        }
                        .editorialCard(padding: 15, cornerRadius: 18)
                        .padding(.horizontal, 16)
                    }
                }
            }
            .padding(.vertical, 12)
        }
        .background(AmbientBackgroundView())
        .navigationTitle("回收站")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !store.trashedEntries.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    Button("清空", role: .destructive) {
                        showingEmptyConfirm = true
                    }
                }
            }
        }
        .alert("清空回收站？", isPresented: $showingEmptyConfirm) {
            Button("彻底清空", role: .destructive) {
                store.emptyTrash()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("回收站中的 \(store.trashedEntries.count) 篇日记及关联媒体将被永久删除，无法恢复。")
        }
    }
}
