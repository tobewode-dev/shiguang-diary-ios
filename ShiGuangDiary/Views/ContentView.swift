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
                    JournalFeedView { template, prompt in
                        editorContext = EditorLaunchContext(date: Date(), template: template, prompt: prompt)
                    }
                case .calendar:
                    CalendarView { targetDate in
                        editorContext = EditorLaunchContext(date: targetDate, template: nil, prompt: nil)
                    }
                case .insights:
                    InsightsView()
                case .settings:
                    SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Floating custom tab bar with center compose button
            floatingTabBar
                .padding(.horizontal, 18)
                .padding(.bottom, 10)

            // Floating Toast Banner
            if let message = store.toastMessage {
                VStack {
                    Text(message)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.82))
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
                initialPrompt: ctx.prompt
            )
        }
    }

    private var floatingTabBar: some View {
        HStack(spacing: 0) {
            tabButton(tab: .journal, icon: "text.book.closed.fill", label: "日记")
            tabButton(tab: .calendar, icon: "calendar", label: "日历")

            // Center Floating Compose Button
            Button {
                let impact = UIImpactFeedbackGenerator(style: .medium)
                impact.impactOccurred()
                editorContext = EditorLaunchContext(date: Date(), template: nil, prompt: nil)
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
