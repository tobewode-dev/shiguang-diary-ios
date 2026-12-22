import SwiftUI
import UIKit

enum PosterStyle: String, CaseIterable, Identifiable {
    case warmPaper = "暖纸"
    case twilightNight = "暗夜"
    case editorial = "杂志"
    case polaroid = "拍立得"

    var id: String { rawValue }
}

struct ShareCardSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette
    let entry: DiaryEntry

    @State private var selectedStyle: PosterStyle = .warmPaper
    @State private var showPhotos = true
    @State private var showLocation = true
    @State private var renderedImage: UIImage?
    @State private var showShareSheet = false

    private var coverPhoto: UIImage? {
        guard showPhotos, let first = entry.photoFilenames.first else { return nil }
        return store.loadPhoto(filename: first)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                ScrollView {
                    SharePosterCanvas(
                        entry: entry,
                        notebookName: store.notebook(for: entry.notebookId).name,
                        coverPhoto: coverPhoto,
                        style: selectedStyle,
                        showLocation: showLocation,
                        authorName: store.settings.userDisplayName
                    )
                    .shadow(color: Color.black.opacity(0.14), radius: 18, x: 0, y: 10)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 20)
                }

                VStack(spacing: 12) {
                    Picker("海报风格", selection: $selectedStyle) {
                        ForEach(PosterStyle.allCases) { style in
                            Text(style.rawValue).tag(style)
                        }
                    }
                    .pickerStyle(.segmented)

                    HStack(spacing: 16) {
                        if !entry.photoFilenames.isEmpty {
                            Toggle("封面图", isOn: $showPhotos)
                                .font(.system(size: 13, weight: .medium))
                                .tint(palette.accent)
                        }
                        if entry.location != nil {
                            Toggle("显示地点", isOn: $showLocation)
                                .font(.system(size: 13, weight: .medium))
                                .tint(palette.accent)
                        }
                    }

                    HStack(spacing: 12) {
                        Button {
                            if let img = renderPoster() {
                                UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                                Haptics.success(enabled: store.hapticsEnabled)
                                store.showToast("已保存海报到相册 🖼️")
                            }
                        } label: {
                            Label("保存相册", systemImage: "square.and.arrow.down")
                                .font(.system(size: 15, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(palette.surfaceElevated)
                                .foregroundColor(palette.primaryText)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        Button {
                            if let img = renderPoster() {
                                renderedImage = img
                                showShareSheet = true
                            }
                        } label: {
                            Label("分享好友", systemImage: "square.and.arrow.up")
                                .font(.system(size: 15, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(palette.accent)
                                .foregroundColor(palette.onAccent)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                }
                .padding()
                .background(palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: -4)
            }
            .background(AmbientBackgroundView())
            .navigationTitle("生成日记卡片")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .sheet(isPresented: $showShareSheet) {
                if let img = renderedImage {
                    ShareSheet(activityItems: [img])
                }
            }
        }
    }

    @MainActor
    private func renderPoster() -> UIImage? {
        let canvas = SharePosterCanvas(
            entry: entry,
            notebookName: store.notebook(for: entry.notebookId).name,
            coverPhoto: coverPhoto,
            style: selectedStyle,
            showLocation: showLocation,
            authorName: store.settings.userDisplayName
        )
        .frame(width: 360)

        let renderer = ImageRenderer(content: canvas)
        renderer.scale = 3.0
        return renderer.uiImage
    }
}

struct SharePosterCanvas: View {
    let entry: DiaryEntry
    let notebookName: String
    let coverPhoto: UIImage?
    let style: PosterStyle
    let showLocation: Bool
    let authorName: String

    private var bg: some View {
        Group {
            switch style {
            case .warmPaper:
                LinearGradient(colors: [Color(hex: "#FCF7F0"), Color(hex: "#F2E7D8")], startPoint: .topLeading, endPoint: .bottomTrailing)
            case .twilightNight:
                LinearGradient(colors: [Color(hex: "#2B212A"), Color(hex: "#18151D")], startPoint: .topLeading, endPoint: .bottomTrailing)
            case .editorial, .polaroid:
                Color.white
            }
        }
    }

    private var primaryColor: Color {
        style == .twilightNight ? Color(hex: "#F7EDE2") : Color(hex: "#2B211B")
    }

    private var secondaryColor: Color {
        style == .twilightNight ? Color(hex: "#BBA99F") : Color(hex: "#7A6A5E")
    }

    private var accentColor: Color {
        style == .twilightNight ? Color(hex: "#E6A673") : Color(hex: "#C86D49")
    }

    var body: some View {
        if style == .polaroid {
            polaroidBody
        } else {
            standardBody
        }
    }

    private var polaroidBody: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let photo = coverPhoto {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 240)
                    .frame(maxWidth: .infinity)
                    .clipped()
            } else {
                ZStack {
                    LinearGradient(
                        colors: [entry.mood.color.opacity(0.28), Color(hex: "#F8EEE4")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(height: 190)
                    VStack(spacing: 10) {
                        Text(entry.mood.emoji)
                            .font(.system(size: 56))
                        Text(entry.displayTitle)
                            .font(.system(size: 18, weight: .bold, design: .serif))
                            .foregroundColor(Color(hex: "#2B211B"))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 18)
                    }
                }
            }

            if coverPhoto != nil {
                Text(entry.displayTitle)
                    .font(.system(size: 18, weight: .bold, design: .serif))
                    .foregroundColor(primaryColor)
            }

            Text(entry.previewText)
                .font(.system(size: 13, design: .serif))
                .foregroundColor(primaryColor.opacity(0.84))
                .lineSpacing(6)
                .lineLimit(6)

            HStack {
                Text("\(DiaryDateFormatter.shortFullDate(entry.date)) · \(entry.mood.emoji)")
                    .font(.system(size: 11, weight: .medium, design: .serif))
                    .italic()
                    .foregroundColor(secondaryColor)
                Spacer()
                Text("拾光日记")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(accentColor)
            }
            .padding(.top, 8)
            .padding(.bottom, 10)
        }
        .padding(16)
        .padding(.bottom, 12)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(Color.black.opacity(0.08), lineWidth: 1))
    }

    private var standardBody: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(DiaryDateFormatter.dayNumber(entry.date))
                        .font(.system(size: 38, weight: .bold, design: .serif))
                        .foregroundColor(accentColor)
                    Text(DiaryDateFormatter.monthTitle(entry.date) + " · " + DiaryDateFormatter.weekdayShort(entry.date))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(secondaryColor)
                }
                Spacer()
                HStack(spacing: 5) {
                    Text(entry.mood.emoji)
                    Text(entry.mood.label)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(primaryColor)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(accentColor.opacity(style == .twilightNight ? 0.22 : 0.12))
                .clipShape(Capsule())
            }

            if let photo = coverPhoto {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 180)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            Text(entry.displayTitle)
                .font(.system(size: 21, weight: .bold, design: .serif))
                .foregroundColor(primaryColor)
                .lineSpacing(4)

            Text(entry.previewText)
                .font(.system(size: 14, weight: .regular, design: .serif))
                .foregroundColor(primaryColor.opacity(0.88))
                .lineSpacing(7)
                .lineLimit(12)

            Rectangle()
                .fill(accentColor.opacity(0.28))
                .frame(height: 1)

            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("拾光日记 · \(notebookName)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(accentColor)
                    if showLocation, let loc = entry.location, !loc.name.isEmpty {
                        Text(loc.name)
                            .font(.system(size: 10))
                            .foregroundColor(secondaryColor)
                    }
                }
                Spacer()
                Text("— \(authorName)")
                    .font(.system(size: 11, design: .serif))
                    .italic()
                    .foregroundColor(secondaryColor)
            }
        }
        .padding(24)
        .background(bg)
        .clipShape(RoundedRectangle(cornerRadius: style == .editorial ? 8 : 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: style == .editorial ? 8 : 24, style: .continuous)
                .stroke(accentColor.opacity(style == .editorial ? 0.2 : 0.12), lineWidth: 1)
        )
    }
}
