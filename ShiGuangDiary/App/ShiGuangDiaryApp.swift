import SwiftUI

@main
struct ShiGuangDiaryApp: App {
    @StateObject private var store = DiaryStore()
    @StateObject private var lockManager = AppLockManager()
    @Environment(\.scenePhase) private var scenePhase

    @State private var showPrivacyBlur = false
    @State private var didConfigureLock = false
    @State private var showingOnboarding = false

    var body: some Scene {
        let palette = ThemePalette(theme: store.settings.theme)

        WindowGroup {
            ZStack {
                ContentView()
                    .environmentObject(store)
                    .environmentObject(lockManager)
                    .environment(\.palette, palette)
                    .preferredColorScheme(store.settings.appearance.colorScheme)
                    .tint(palette.accent)

                if showingOnboarding {
                    OnboardingView {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            showingOnboarding = false
                        }
                    }
                    .environmentObject(store)
                    .environment(\.palette, palette)
                    .transition(.opacity)
                    .zIndex(90)
                }

                if store.settings.appLockEnabled && !lockManager.isUnlocked {
                    AppLockView()
                        .environmentObject(store)
                        .environmentObject(lockManager)
                        .environment(\.palette, palette)
                        .transition(.opacity)
                        .zIndex(100)
                }

                if showPrivacyBlur && store.settings.appLockEnabled {
                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .ignoresSafeArea()
                        .overlay(
                            VStack(spacing: 12) {
                                Image(systemName: "lock.fill")
                                    .font(.system(size: 32))
                                    .foregroundColor(palette.accent)
                                Text("拾光日记")
                                    .font(.system(size: 20, weight: .bold, design: .serif))
                                    .foregroundColor(palette.primaryText)
                            }
                        )
                        .zIndex(200)
                }
            }
            .onAppear {
                if !didConfigureLock {
                    didConfigureLock = true
                    lockManager.configureInitialState(settings: store.settings)
                    if !(store.settings.hasSeenOnboarding ?? false) {
                        showingOnboarding = true
                    }
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                switch newPhase {
                case .background:
                    showPrivacyBlur = true
                    lockManager.lockIfNeeded(settings: store.settings)
                case .inactive:
                    showPrivacyBlur = true
                case .active:
                    showPrivacyBlur = false
                @unknown default:
                    showPrivacyBlur = false
                }
            }
        }
    }
}
