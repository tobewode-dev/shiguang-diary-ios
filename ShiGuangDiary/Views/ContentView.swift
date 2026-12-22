import SwiftUI

enum MainTab: Int, CaseIterable {
    case journal
    case calendar
    case insights
    case settings
}

struct EditorLaunchContext: Identifiable {
    let id = UUID()
    let date: Date?
    let template: WritingTemplate?
    let prompt: DailyPrompt?
    let isTimeCapsule: Bool
    let resumeDraft: Bool
}

struct ContentView: View {
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette

    @State private var selectedTab: MainTab = .journal
    @State private var editorContext: EditorLaunchContext?

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case .journal:
                    JournalFeedView { template, prompt, isCapsule, resumeDraft in
                        editorContext = EditorLaunchContext(
                            date: Date(),
                            template: template,
                            prompt: prompt,
                            isTimeCapsule: isCapsule,
                            resumeDraft: resumeDraft
                        )
                    }
                case .calendar:
                    CalendarView { targetDate in
                        editorContext = EditorLaunchContext(
                            date: targetDate,
                            template: nil,
                            prompt: nil,
                            isTimeCapsule: false,
                            resumeDraft: false
                        )
                    }
                case .insights:
                    InsightsView()
                case .settings:
                    SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            floatingTabBar
                .padding(.horizontal, 18)
                .padding(.bottom, 10)

            if let message = store.toastMessage {
                VStack {
                    Text(message)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.84))
                        .clipShape(Capsule())
                        .shadow(color: Color.black.opacity(0.18), radius: 10, x: 0, y: 4)
                        .padding(.top, 12)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(99)
            }
        }
        .ignoresSafeArea(.keyboard)
        .sheet(item: $editorContext) { ctx in
            EntryEditorView(
                existingEntry: nil,
                initialDate: ctx.date,
                initialTemplate: ctx.template,
                initialPrompt: ctx.prompt,
                startAsTimeCapsule: ctx.isTimeCapsule,
                resumeDraft: ctx.resumeDraft
            )
        }
    }

    private var floatingTabBar: some View {
        HStack(spacing: 0) {
            tabButton(tab: .journal, icon: "text.book.closed.fill", label: "日记")
            tabButton(tab: .calendar, icon: "calendar", label: "日历")

            Button {
                Haptics.medium(enabled: store.hapticsEnabled)
                editorContext = EditorLaunchContext(
                    date: Date(),
                    template: nil,
                    prompt: nil,
                    isTimeCapsule: false,
                    resumeDraft: false
                )
            } label: {
                ZStack {
                    Circle()
                        .fill(palette.heroGradient)
                        .frame(width: 54, height: 54)
                        .shadow(color: palette.accent.opacity(0.38), radius: 12, x: 0, y: 6)
                    Image(systemName: "plus")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(palette.onAccent)
                }
            }
            .offset(y: -12)
            .frame(maxWidth: .infinity)

            tabButton(tab: .insights, icon: "chart.xyaxis.line", label: "洞察")
            tabButton(tab: .settings, icon: "gearshape.fill", label: "设置")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(palette.surface.opacity(0.72))
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(palette.border.opacity(0.7), lineWidth: 0.8)
        )
        .shadow(color: Color.black.opacity(0.10), radius: 18, x: 0, y: 8)
    }

    private func tabButton(tab: MainTab, icon: String, label: String) -> some View {
        let isActive = selectedTab == tab
        return Button {
            Haptics.light(enabled: store.hapticsEnabled)
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                selectedTab = tab
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: isActive ? .bold : .medium))
                    .foregroundColor(isActive ? palette.accent : palette.secondaryText)
                Text(label)
                    .font(.system(size: 10, weight: isActive ? .bold : .medium))
                    .foregroundColor(isActive ? palette.accent : palette.secondaryText)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
