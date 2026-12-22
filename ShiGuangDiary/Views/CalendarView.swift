import SwiftUI

struct CalendarView: View {
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette
    let onCreateForDate: (Date) -> Void

    @State private var displayedMonth: Date = Date()
    @State private var selectedDate: Date = Date()

    private let calendar = Calendar.current
    private let weekdayLabels = ["日", "一", "二", "三", "四", "五", "六"]

    private var monthEntriesCount: Int {
        store.entries.filter {
            calendar.isDate($0.date, equalTo: displayedMonth, toGranularity: .month)
        }.count
    }

    private var selectedDayEntries: [DiaryEntry] {
        store.entries(on: selectedDate)
    }

    private var calendarCells: [Date?] {
        guard let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: displayedMonth)),
              let range = calendar.range(of: .day, in: .month, for: monthStart) else {
            return []
        }
        let firstWeekday = calendar.component(.weekday, from: monthStart) // 1 = Sun
        var cells: [Date?] = Array(repeating: nil, count: firstWeekday - 1)
        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: monthStart) {
                cells.append(date)
            }
        }
        while cells.count % 7 != 0 {
            cells.append(nil)
        }
        return cells
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Header
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("情绪日历")
                                .font(.system(size: 26, weight: .bold, design: .serif))
                                .foregroundColor(palette.primaryText)
                            Text("本月已记录 \(monthEntriesCount) 篇拾光")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(palette.secondaryText)
                        }
                        Spacer()
                        Button {
                            withAnimation(.spring(response: 0.35)) {
                                displayedMonth = Date()
                                selectedDate = Date()
                            }
                        } label: {
                            Text("回到今天")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(palette.accent)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(palette.accent.opacity(0.12))
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 6)

                    // Month grid card
                    VStack(spacing: 14) {
                        HStack {
                            Button { shiftMonth(by: -1) } label: {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(palette.primaryText)
                                    .frame(width: 34, height: 34)
                                    .background(palette.surfaceElevated)
                                    .clipShape(Circle())
                            }
                            Spacer()
                            Text(DiaryDateFormatter.monthTitle(displayedMonth))
                                .font(.system(size: 18, weight: .bold, design: .serif))
                                .foregroundColor(palette.primaryText)
                            Spacer()
                            Button { shiftMonth(by: 1) } label: {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(palette.primaryText)
                                    .frame(width: 34, height: 34)
                                    .background(palette.surfaceElevated)
                                    .clipShape(Circle())
                            }
                        }

                        // Weekday headers
                        HStack(spacing: 0) {
                            ForEach(weekdayLabels, id: \.self) { label in
                                Text(label)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(palette.secondaryText)
                                    .frame(maxWidth: .infinity)
                            }
                        }

                        // Days grid
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 8) {
                            ForEach(Array(calendarCells.enumerated()), id: \.offset) { _, dateOpt in
                                if let date = dateOpt {
                                    dayCell(for: date)
                                } else {
                                    Color.clear.frame(height: 46)
                                }
                            }
                        }
                    }
                    .editorialCard(padding: 16, cornerRadius: 22)
                    .padding(.horizontal, 16)

                    // Selected date entries
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(DiaryDateFormatter.fullDate(selectedDate))
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(palette.primaryText)
                            Spacer()
                            Button {
                                onCreateForDate(selectedDate)
                            } label: {
                                Label("补写这天", systemImage: "plus")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(palette.onAccent)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .background(palette.accent)
                                    .clipShape(Capsule())
                            }
                        }

                        if selectedDayEntries.isEmpty {
                            HStack(spacing: 12) {
                                Image(systemName: "sun.haze")
                                    .font(.system(size: 24))
                                    .foregroundColor(palette.accent.opacity(0.65))
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("这一天还是空白的")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(palette.primaryText)
                                    Text("点击右上角“补写这天”，把回忆填进来吧。")
                                        .font(.system(size: 12))
                                        .foregroundColor(palette.secondaryText)
                                }
                                Spacer()
                            }
                            .editorialCard(padding: 16, cornerRadius: 18)
                        } else {
                            ForEach(selectedDayEntries) { entry in
                                NavigationLink {
                                    EntryDetailView(entryId: entry.id)
                                } label: {
                                    EntryCardView(entry: entry, compact: true)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 16)

                    // On This Day list if available
                    let memories = store.onThisDayEntries
                    if !memories.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 6) {
                                Image(systemName: "clock.arrow.circlepath")
                                    .foregroundColor(palette.accent)
                                Text("往年今日")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(palette.primaryText)
                            }
                            ForEach(memories) { entry in
                                NavigationLink {
                                    EntryDetailView(entryId: entry.id)
                                } label: {
                                    EntryCardView(entry: entry, compact: true)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    Color.clear.frame(height: 92)
                }
            }
            .background(palette.background.ignoresSafeArea())
            .navigationBarHidden(true)
        }
    }

    private func dayCell(for date: Date) -> some View {
        let dayEntries = store.entries(on: date)
        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
        let isToday = calendar.isDateInToday(date)
        let dayNum = calendar.component(.day, from: date)

        return Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                selectedDate = date
            }
        } label: {
            VStack(spacing: 4) {
                Text("\(dayNum)")
                    .font(.system(size: 14, weight: isSelected || isToday ? .bold : .medium, design: .rounded))
                    .foregroundColor(isSelected ? palette.onAccent : (isToday ? palette.accent : palette.primaryText))

                HStack(spacing: 3) {
                    ForEach(Array(dayEntries.prefix(3))) { entry in
                        Circle()
                            .fill(isSelected ? palette.onAccent.opacity(0.9) : entry.mood.color)
                            .frame(width: 5, height: 5)
                    }
                }
                .frame(height: 6)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? palette.accent : (isToday ? palette.accent.opacity(0.11) : Color.clear))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isToday && !isSelected ? palette.accent.opacity(0.5) : Color.clear, lineWidth: 1.2)
            )
        }
        .buttonStyle(.plain)
    }

    private func shiftMonth(by value: Int) {
        if let next = calendar.date(byAdding: .month, value: value, to: displayedMonth) {
            withAnimation(.spring(response: 0.35)) {
                displayedMonth = next
            }
        }
    }
}
