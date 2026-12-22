import SwiftUI

struct WrappedReviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette

    @State private var period: WrappedPeriod = .thisMonth
    @State private var pageIndex: Int = 0
    @State private var shareImage: UIImage?
    @State private var showingShare = false

    private var summary: WrappedSummary {
        store.wrappedSummary(period: period)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Picker("周期", selection: $period) {
                    ForEach(WrappedPeriod.allCases) { p in
                        Text(p.rawValue).tag(p)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 20)

                TabView(selection: $pageIndex) {
                    overviewCard.tag(0)
                    moodAndRhythmCard.tag(1)
                    highlightCard.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .frame(maxHeight: 500)

                HStack(spacing: 12) {
                    Button {
                        if let img = renderSummaryPoster() {
                            UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                            Haptics.success(enabled: store.hapticsEnabled)
                            store.showToast("已保存回顾海报到相册 🎉")
                        }
                    } label: {
                        Label("保存长图", systemImage: "square.and.arrow.down")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(palette.surface)
                            .foregroundColor(palette.primaryText)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.border, lineWidth: 0.8))
                    }

                    Button {
                        if let img = renderSummaryPoster() {
                            shareImage = img
                            showingShare = true
                        }
                    } label: {
                        Label("分享回顾", systemImage: "square.and.arrow.up")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(palette.accent)
                            .foregroundColor(palette.onAccent)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
            .background(AmbientBackgroundView())
            .navigationTitle("拾光回顾")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .sheet(isPresented: $showingShare) {
                if let img = shareImage {
                    ShareSheet(activityItems: [img])
                }
            }
        }
    }

    private var overviewCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("SHIGUANG WRAPPED")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.6)
                    .foregroundColor(.white.opacity(0.8))
                Spacer()
                Text(summary.periodLabel)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.2))
                    .clipShape(Capsule())
            }

            Spacer()

            Text("这一段时光里，\n你认真记录下了")
                .font(.system(size: 24, weight: .bold, design: .serif))
                .foregroundColor(.white)
                .lineSpacing(6)

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(summary.totalWords)")
                    .font(.system(size: 56, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Text("字")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white.opacity(0.85))
            }

            HStack(spacing: 14) {
                wrappedPill(value: "\(summary.entryCount)", label: "篇日记")
                wrappedPill(value: "\(summary.activeDays)", label: "记录天数")
                wrappedPill(value: "\(summary.photoCount + summary.audioCount)", label: "声影片段")
            }

            Spacer()

            Text("左滑继续查看你的情绪密码 →")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.75))
        }
        .padding(26)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.heroGradient)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: palette.accent.opacity(0.3), radius: 18, x: 0, y: 10)
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private var moodAndRhythmCard: some View {
        let mood = summary.dominantMood ?? .calm
        return VStack(alignment: .leading, spacing: 20) {
            Text("情绪与节律")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(mood.color)

            Spacer()

            VStack(alignment: .leading, spacing: 10) {
                Text(mood.emoji)
                    .font(.system(size: 52))
                Text("你的主色调是「\(mood.label)」")
                    .font(.system(size: 24, weight: .bold, design: .serif))
                    .foregroundColor(palette.primaryText)
                Text(String(format: "平均心情指数 %.1f / 5.0", summary.averageMoodScore))
                    .font(.system(size: 14))
                    .foregroundColor(palette.secondaryText)
            }

            Divider()

            VStack(alignment: .leading, spacing: 12) {
                rhythmRow(icon: "moon.stars.fill", title: "最爱写作时段", value: summary.peakHourLabel)
                if let tag = summary.topTag {
                    rhythmRow(icon: "tag.fill", title: "高频关键词", value: "#\(tag)")
                }
                if let loc = summary.topLocation {
                    rhythmRow(icon: "location.fill", title: "最常记录地点", value: loc)
                }
            }

            Spacer()
        }
        .padding(26)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .editorialCard(padding: 0, cornerRadius: 28)
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private var highlightCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("高光篇章")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(palette.accent)

            Spacer()

            if let entry = summary.highlightEntry {
                Text(DiaryDateFormatter.shortFullDate(entry.date))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(palette.secondaryText)
                Text(entry.displayTitle)
                    .font(.system(size: 22, weight: .bold, design: .serif))
                    .foregroundColor(palette.primaryText)
                    .lineSpacing(4)
                Text(entry.previewText)
                    .font(.system(size: 14, design: .serif))
                    .foregroundColor(palette.primaryText.opacity(0.85))
                    .lineSpacing(7)
                    .lineLimit(8)
                HStack {
                    Text("\(entry.mood.emoji) \(entry.mood.label)")
                    Spacer()
                    Text("\(entry.wordCount) 字")
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(palette.accent)
            } else {
                Text("这一周期还没有日记记录，\n今天写下的第一句话，就是最好的开始。")
                    .font(.system(size: 16, design: .serif))
                    .foregroundColor(palette.secondaryText)
                    .lineSpacing(6)
            }

            Spacer()

            Text("拾光日记 · \(store.settings.userDisplayName)")
                .font(.system(size: 12, design: .serif))
                .italic()
                .foregroundColor(palette.secondaryText)
        }
        .padding(26)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            LinearGradient(
                colors: [Color(hex: "#FCF7F0"), Color(hex: "#F1E3D2")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(palette.accent.opacity(0.22), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.08), radius: 14, x: 0, y: 8)
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private func wrappedPill(value: String, label: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.85))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.18))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func rhythmRow(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(palette.accent)
                .frame(width: 28, height: 28)
                .background(palette.accent.opacity(0.12))
                .clipShape(Circle())
            Text(title)
                .font(.system(size: 13))
                .foregroundColor(palette.secondaryText)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(palette.primaryText)
        }
    }

    @MainActor
    private func renderSummaryPoster() -> UIImage? {
        let poster = VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("拾光日记 · \(summary.periodLabel)回顾")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white.opacity(0.9))
                Spacer()
                if let m = summary.dominantMood {
                    Text("\(m.emoji) \(m.label)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.22))
                        .clipShape(Capsule())
                }
            }

            Text("这一段时光，\n我写下了 \(summary.totalWords) 字")
                .font(.system(size: 28, weight: .bold, design: .serif))
                .foregroundColor(.white)
                .lineSpacing(6)

            HStack(spacing: 12) {
                wrappedPill(value: "\(summary.entryCount)", label: "篇日记")
                wrappedPill(value: "\(summary.activeDays)", label: "记录天数")
                wrappedPill(value: "\(summary.photoCount + summary.audioCount)", label: "声影")
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("最爱写作时段：\(summary.peakHourLabel)")
                if let tag = summary.topTag { Text("高频标签：#\(tag)") }
                if let loc = summary.topLocation { Text("常去地点：\(loc)") }
            }
            .font(.system(size: 13, weight: .medium))
            .foregroundColor(.white.opacity(0.92))

            if let entry = summary.highlightEntry {
                VStack(alignment: .leading, spacing: 6) {
                    Text("高光篇章 · \(entry.displayTitle)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                    Text(entry.previewText)
                        .font(.system(size: 12, design: .serif))
                        .foregroundColor(.white.opacity(0.85))
                        .lineLimit(3)
                        .lineSpacing(4)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            Text("— \(store.settings.userDisplayName) · ShiGuang Diary v2.0")
                .font(.system(size: 11, design: .serif))
                .italic()
                .foregroundColor(.white.opacity(0.75))
        }
        .padding(26)
        .frame(width: 360)
        .background(palette.heroGradient)

        let renderer = ImageRenderer(content: poster)
        renderer.scale = 3.0
        return renderer.uiImage
    }
}
