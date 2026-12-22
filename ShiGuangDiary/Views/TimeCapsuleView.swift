import SwiftUI

struct TimeCapsuleView: View {
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette
    let onComposeCapsule: () -> Void

    private var sealedCapsules: [DiaryEntry] {
        store.timeCapsules.filter { $0.isSealed }
    }

    private var unlockedCapsules: [DiaryEntry] {
        store.timeCapsules.filter { !$0.isSealed }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                // Hero banner
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.22))
                                .frame(width: 44, height: 44)
                            Image(systemName: "envelope.badge.shield.half.filled")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(.white)
                        }
                        Spacer()
                        Text("\(sealedCapsules.count) 封待启封")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.2))
                            .clipShape(Capsule())
                    }

                    Text("写给未来的自己")
                        .font(.system(size: 24, weight: .bold, design: .serif))
                        .foregroundColor(.white)
                    Text("将此刻的心愿、困惑或温柔封存起来，约定一个未来的日子再拆开阅读。")
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.9))
                        .lineSpacing(4)

                    Button {
                        Haptics.medium(enabled: store.hapticsEnabled)
                        onComposeCapsule()
                    } label: {
                        Label("封存一封新信", systemImage: "plus")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(palette.accent)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(Color.white)
                            .clipShape(Capsule())
                    }
                    .padding(.top, 4)
                }
                .padding(20)
                .background(palette.heroGradient)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: palette.accent.opacity(0.28), radius: 16, x: 0, y: 8)
                .padding(.horizontal, 16)

                if !sealedCapsules.isEmpty {
                    sectionHeader("待启封", count: sealedCapsules.count, icon: "lock.fill")
                    ForEach(sealedCapsules) { entry in
                        NavigationLink {
                            EntryDetailView(entryId: entry.id)
                        } label: {
                            SealedCapsuleCard(entry: entry)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 16)
                    }
                }

                if !unlockedCapsules.isEmpty {
                    sectionHeader("已启封", count: unlockedCapsules.count, icon: "envelope.open.fill")
                    ForEach(unlockedCapsules) { entry in
                        NavigationLink {
                            EntryDetailView(entryId: entry.id)
                        } label: {
                            EntryCardView(entry: entry, compact: true)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 16)
                    }
                }

                if store.timeCapsules.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "envelope.open")
                            .font(.system(size: 40, weight: .light))
                            .foregroundColor(palette.accent.opacity(0.6))
                        Text("还没有时光胶囊")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(palette.primaryText)
                        Text("写一封 30 天后或一年后的信，送给未来的自己一份惊喜。")
                            .font(.system(size: 13))
                            .foregroundColor(palette.secondaryText)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.vertical, 36)
                    .padding(.horizontal, 24)
                }

                Color.clear.frame(height: 40)
            }
            .padding(.top, 8)
        }
        .background(AmbientBackgroundView())
        .navigationTitle("时光胶囊")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func sectionHeader(_ title: String, count: Int, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(palette.accent)
            Text(title)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(palette.primaryText)
            Text("\(count)")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(palette.secondaryText)
            Spacer()
        }
        .padding(.horizontal, 18)
    }
}

struct SealedCapsuleCard: View {
    @Environment(\.palette) private var palette
    let entry: DiaryEntry

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "#C85A53"), Color(hex: "#9E3E43")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 58, height: 58)
                    .shadow(color: Color(hex: "#C85A53").opacity(0.32), radius: 8, x: 0, y: 4)
                VStack(spacing: 1) {
                    Image(systemName: "seal.fill")
                        .font(.system(size: 18))
                        .foregroundColor(Color(hex: "#FDE6C4"))
                    Text("\(entry.daysUntilUnlock)天")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text("密封信件")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color(hex: "#C85A53"))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Color(hex: "#C85A53").opacity(0.12))
                        .clipShape(Capsule())
                    if let unlock = entry.unlockDate {
                        Text("\(DiaryDateFormatter.shortFullDate(unlock)) 启封")
                            .font(.system(size: 11))
                            .foregroundColor(palette.secondaryText)
                    }
                }

                Text(entry.displayTitle)
                    .font(.system(size: 16, weight: .bold, design: .serif))
                    .foregroundColor(palette.primaryText)
                    .lineLimit(1)

                Text("写于 \(DiaryDateFormatter.shortFullDate(entry.date)) · \(entry.mood.emoji) \(entry.mood.label)")
                    .font(.system(size: 12))
                    .foregroundColor(palette.secondaryText)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(palette.secondaryText)
        }
        .editorialCard(padding: 14, cornerRadius: 20)
    }
}
