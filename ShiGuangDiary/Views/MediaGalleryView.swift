import SwiftUI

enum MediaTab: String, CaseIterable, Identifiable {
    case photos = "影像照片"
    case audio = "语音碎片"

    var id: String { rawValue }
}

struct MediaGalleryView: View {
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette
    @StateObject private var audioManager = AudioRecorderManager()

    @State private var selectedTab: MediaTab = .photos
    @State private var lightboxIndex: Int?
    @State private var showingLightbox = false

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        VStack(spacing: 0) {
            Picker("媒体类型", selection: $selectedTab) {
                ForEach(MediaTab.allCases) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            ScrollView {
                if selectedTab == .photos {
                    photosSection
                } else {
                    audioSection
                }
                Color.clear.frame(height: 40)
            }
        }
        .background(AmbientBackgroundView())
        .navigationTitle("影像记忆墙")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { audioManager.stopPlayback() }
        .fullScreenCover(isPresented: $showingLightbox) {
            let images = store.allPhotoItems.compactMap { store.loadPhoto(filename: $0.filename) }
            if let idx = lightboxIndex, !images.isEmpty {
                PhotoLightboxView(images: images, selectedIndex: min(idx, images.count - 1))
            }
        }
    }

    @ViewBuilder
    private var photosSection: some View {
        let items = store.allPhotoItems
        if items.isEmpty {
            emptyState(
                icon: "photo.on.rectangle.angled",
                title: "还没有收集到照片",
                subtitle: "在写日记时添加照片，它们会自动汇集成一座影像画廊。"
            )
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text("共 \(items.count) 张记忆瞬间")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(palette.secondaryText)
                    .padding(.horizontal, 18)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        if let img = store.loadPhoto(filename: item.filename) {
                            VStack(alignment: .leading, spacing: 0) {
                                Button {
                                    lightboxIndex = index
                                    showingLightbox = true
                                } label: {
                                    Image(uiImage: img)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(height: index % 3 == 0 ? 190 : 155)
                                        .frame(maxWidth: .infinity)
                                        .clipped()
                                }
                                .buttonStyle(.plain)

                                NavigationLink {
                                    EntryDetailView(entryId: item.entryId)
                                } label: {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.entryTitle)
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundColor(palette.primaryText)
                                            .lineLimit(1)
                                        HStack(spacing: 4) {
                                            Text(item.mood.emoji)
                                                .font(.system(size: 10))
                                            Text(DiaryDateFormatter.shortMonthDay(item.date))
                                                .font(.system(size: 10, weight: .medium))
                                                .foregroundColor(palette.secondaryText)
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                                .font(.system(size: 9, weight: .semibold))
                                                .foregroundColor(palette.secondaryText)
                                        }
                                    }
                                    .padding(10)
                                }
                                .buttonStyle(.plain)
                            }
                            .background(palette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(palette.border.opacity(0.6), lineWidth: 0.7)
                            )
                            .shadow(color: Color.black.opacity(0.045), radius: 8, x: 0, y: 4)
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.top, 4)
        }
    }

    @ViewBuilder
    private var audioSection: some View {
        let items = store.allAudioItems
        if items.isEmpty {
            emptyState(
                icon: "waveform",
                title: "还没有录制语音",
                subtitle: "在编辑器中录下环境声、想法或深夜独白，都会保存在这里。"
            )
        } else {
            VStack(spacing: 12) {
                Text("共 \(items.count) 段声音记忆")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(palette.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 18)

                ForEach(items) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        NavigationLink {
                            EntryDetailView(entryId: item.entryId)
                        } label: {
                            HStack {
                                Text(item.mood.emoji)
                                Text(item.entryTitle)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(palette.primaryText)
                                    .lineLimit(1)
                                Spacer()
                                Text(DiaryDateFormatter.shortMonthDay(item.date))
                                    .font(.system(size: 11))
                                    .foregroundColor(palette.secondaryText)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10))
                                    .foregroundColor(palette.secondaryText)
                            }
                        }
                        .buttonStyle(.plain)

                        AudioAttachmentRow(
                            manager: audioManager,
                            attachment: item.attachment,
                            fileURL: store.audioURL(for: item.attachment.filename)
                        )
                    }
                    .editorialCard(padding: 14, cornerRadius: 18)
                    .padding(.horizontal, 16)
                }
            }
            .padding(.top, 4)
        }
    }

    private func emptyState(icon: String, title: String, subtitle: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 42, weight: .light))
                .foregroundColor(palette.accent.opacity(0.65))
            Text(title)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(palette.primaryText)
            Text(subtitle)
                .font(.system(size: 13))
                .foregroundColor(palette.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 64)
    }
}
