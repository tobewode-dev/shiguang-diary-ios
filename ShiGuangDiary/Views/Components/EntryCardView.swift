import SwiftUI

struct EntryCardView: View {
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette
    let entry: DiaryEntry
    var compact: Bool = false

    private var notebook: Notebook {
        store.notebook(for: entry.notebookId)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Top metadata row
            HStack(alignment: .center, spacing: 8) {
                if entry.isSealed {
                    HStack(spacing: 5) {
                        Image(systemName: "seal.fill")
                            .font(.system(size: 10))
                        Text("时光胶囊 · 剩\(entry.daysUntilUnlock)天")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundColor(Color(hex: "#C85A53"))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color(hex: "#C85A53").opacity(0.13))
                    .clipShape(Capsule())
                } else {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(entry.mood.color)
                            .frame(width: 8, height: 8)
                        Text(entry.mood.label)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(entry.mood.color)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(entry.mood.color.opacity(0.12))
                    .clipShape(Capsule())
                }

                if let weather = entry.weather, !entry.isSealed {
                    Image(systemName: weather.symbolName)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(weather.tintColor)
                }

                Text("\(DiaryDateFormatter.shortMonthDay(entry.date)) · \(DiaryDateFormatter.timeOnly(entry.date))")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(palette.secondaryText)

                Spacer(minLength: 4)

                if entry.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 11))
                        .foregroundColor(palette.accent)
                }
                if entry.isFavorite {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 12))
                        .foregroundColor(Color(hex: "#E86A5E"))
                }
            }

            // Title & excerpt
            VStack(alignment: .leading, spacing: 6) {
                Text(entry.displayTitle)
                    .font(.system(size: compact ? 16 : 18, weight: .bold, design: store.settings.fontStyle.design))
                    .foregroundColor(palette.primaryText)
                    .lineLimit(2)

                if !entry.previewText.isEmpty {
                    Text(entry.previewText)
                        .font(.system(size: 14, weight: .regular, design: store.settings.fontStyle.design))
                        .foregroundColor(entry.isSealed ? Color(hex: "#C85A53").opacity(0.85) : palette.secondaryText)
                        .lineSpacing(4)
                        .lineLimit(compact ? 2 : 3)
                }
            }

            if !entry.photoFilenames.isEmpty && !compact && !entry.isSealed {
                photoStrip
            }

            // Footer
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    Image(systemName: notebook.icon)
                        .font(.system(size: 10, weight: .semibold))
                    Text(notebook.name)
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundColor(notebook.color)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(notebook.color.opacity(0.11))
                .clipShape(Capsule())

                if !entry.audioAttachments.isEmpty && !entry.isSealed {
                    HStack(spacing: 3) {
                        Image(systemName: "waveform")
                            .font(.system(size: 10, weight: .semibold))
                        Text("\(entry.audioAttachments.count)")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundColor(palette.accent)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(palette.accent.opacity(0.1))
                    .clipShape(Capsule())
                }

                if let loc = entry.location, !loc.name.isEmpty, !compact {
                    HStack(spacing: 3) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 9))
                        Text(loc.name)
                            .font(.system(size: 11))
                            .lineLimit(1)
                    }
                    .foregroundColor(palette.secondaryText)
                }

                Spacer(minLength: 4)

                if store.settings.showWordCount && !entry.isSealed {
                    Text("\(entry.wordCount) 字")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(palette.secondaryText.opacity(0.85))
                }
            }

            if !entry.tags.isEmpty && !compact {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(entry.tags.prefix(5), id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(palette.secondaryText)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(palette.surfaceElevated)
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
        .editorialCard(padding: compact ? 14 : 16, cornerRadius: 20)
    }

    @ViewBuilder
    private var photoStrip: some View {
        let filenames = Array(entry.photoFilenames.prefix(3))
        HStack(spacing: 8) {
            ForEach(Array(filenames.enumerated()), id: \.offset) { index, filename in
                if let img = store.loadPhoto(filename: filename) {
                    ZStack(alignment: .bottomTrailing) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: filenames.count == 1 ? 170 : 92)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                        if index == 2 && entry.photoFilenames.count > 3 {
                            Text("+\(entry.photoFilenames.count - 3)")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.black.opacity(0.55))
                                .clipShape(Capsule())
                                .padding(6)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Grid Magazine Card View (v2.0)

struct EntryGridCardView: View {
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette
    let entry: DiaryEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !entry.isSealed, let firstPhoto = entry.photoFilenames.first, let img = store.loadPhoto(filename: firstPhoto) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 112)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            } else {
                HStack {
                    if entry.isSealed {
                        Image(systemName: "seal.fill")
                            .foregroundColor(Color(hex: "#C85A53"))
                    } else {
                        Text(entry.mood.emoji)
                            .font(.system(size: 20))
                    }
                    Spacer()
                    if entry.isFavorite {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 11))
                            .foregroundColor(Color(hex: "#E86A5E"))
                    }
                }
                .padding(.vertical, 2)
            }

            Text(entry.displayTitle)
                .font(.system(size: 14, weight: .bold, design: store.settings.fontStyle.design))
                .foregroundColor(palette.primaryText)
                .lineLimit(2)

            Text(entry.previewText)
                .font(.system(size: 12))
                .foregroundColor(entry.isSealed ? Color(hex: "#C85A53") : palette.secondaryText)
                .lineLimit(3)
                .lineSpacing(3)

            Spacer(minLength: 0)

            HStack {
                Text(DiaryDateFormatter.shortMonthDay(entry.date))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(palette.secondaryText)
                Spacer()
                if !entry.isSealed && store.settings.showWordCount {
                    Text("\(entry.wordCount)字")
                        .font(.system(size: 10))
                        .foregroundColor(palette.secondaryText.opacity(0.8))
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: 168, alignment: .topLeading)
        .editorialCard(padding: 12, cornerRadius: 18)
    }
}
