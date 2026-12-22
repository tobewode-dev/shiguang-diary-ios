import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette
    let onFinish: () -> Void

    @State private var page = 0
    @State private var nickname = ""

    var body: some View {
        ZStack {
            AmbientBackgroundView()

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    if page < 2 {
                        Button("跳过") {
                            completeOnboarding()
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(palette.secondaryText)
                        .padding()
                    }
                }

                TabView(selection: $page) {
                    onboardingPage(
                        symbol: "sun.horizon.fill",
                        badge: "SHIGUANG v2.0",
                        title: "温柔收藏\n每一刻闪光的生活",
                        desc: "将文字、照片、语音与情绪织成私密的数字信笺。内置 6 套治愈配色主题，陪你安静书写。"
                    ).tag(0)

                    onboardingPage(
                        symbol: "envelope.badge.shield.half.filled",
                        badge: "时光胶囊 · 影像墙",
                        title: "写给未来的信\n与会呼吸的情绪地图",
                        desc: "封存等待启封的时光胶囊，用 Swift Charts 看见情绪节律，在影像墙与年度回顾里重逢更好的自己。"
                    ).tag(1)

                    profileSetupPage.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                Button {
                    Haptics.light(enabled: store.hapticsEnabled)
                    if page < 2 {
                        withAnimation(.spring(response: 0.4)) { page += 1 }
                    } else {
                        completeOnboarding()
                    }
                } label: {
                    Text(page < 2 ? "继续" : "开启拾光之旅")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(palette.onAccent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(palette.heroGradient)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .shadow(color: palette.accent.opacity(0.32), radius: 14, x: 0, y: 7)
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 28)
            }
        }
        .onAppear {
            nickname = store.settings.userDisplayName
        }
    }

    private func onboardingPage(symbol: String, badge: String, title: String, desc: String) -> some View {
        VStack(spacing: 24) {
            Spacer()
            ZStack {
                Circle()
                    .fill(palette.accent.opacity(0.14))
                    .frame(width: 148, height: 148)
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .fill(palette.heroGradient)
                    .frame(width: 102, height: 102)
                    .shadow(color: palette.accent.opacity(0.36), radius: 20, x: 0, y: 10)
                Image(systemName: symbol)
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundColor(.white)
            }

            Text(badge)
                .font(.system(size: 11, weight: .bold))
                .tracking(1.6)
                .foregroundColor(palette.accent)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(palette.accent.opacity(0.11))
                .clipShape(Capsule())

            Text(title)
                .font(.system(size: 28, weight: .bold, design: .serif))
                .foregroundColor(palette.primaryText)
                .multilineTextAlignment(.center)
                .lineSpacing(6)

            Text(desc)
                .font(.system(size: 15))
                .foregroundColor(palette.secondaryText)
                .multilineTextAlignment(.center)
                .lineSpacing(6)
                .padding(.horizontal, 34)
            Spacer()
        }
    }

    private var profileSetupPage: some View {
        VStack(spacing: 22) {
            Spacer()
            ZStack {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(palette.heroGradient)
                    .frame(width: 90, height: 90)
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundColor(.white)
            }

            Text("怎样称呼你？")
                .font(.system(size: 28, weight: .bold, design: .serif))
                .foregroundColor(palette.primaryText)

            Text("所有日记、照片与录音都仅保存在你的设备本地，完全私密安心。")
                .font(.system(size: 14))
                .foregroundColor(palette.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)

            TextField("例如：阿满 / 拾光旅人", text: $nickname)
                .font(.system(size: 17, weight: .semibold))
                .multilineTextAlignment(.center)
                .padding(.vertical, 14)
                .padding(.horizontal, 20)
                .background(palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(palette.accent.opacity(0.4), lineWidth: 1.2))
                .padding(.horizontal, 36)
            Spacer()
        }
    }

    private func completeOnboarding() {
        let trimmed = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            store.settings.userDisplayName = trimmed
        }
        store.settings.hasSeenOnboarding = true
        store.saveSettings()
        onFinish()
    }
}
