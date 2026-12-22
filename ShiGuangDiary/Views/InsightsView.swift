import SwiftUI
import Charts

struct InsightsView: View {
    @EnvironmentObject private var store: DiaryStore
    @Environment(\.palette) private var palette
    @State private var chartRangeDays: Int = 14
    @State private var showingWrapped = false

    private var dailyStats: [DailyWordStat] {
        store.recentDailyStats(days: chartRangeDays)
    }

    private var trendPoints: [MoodTrendPoint] {
        store.moodTrend(days: 30)
    }

    private var weeklyProgress: Double {
        let goal = max(1, store.settings.weeklyGoalEntries)
        return min(1.0, Double(store.entriesThisWeek) / Double(goal))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Header
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("洞察与统计")
                                .font(.system(size: 26, weight: .bold, design: .serif))
                                .foregroundColor(palette.primaryText)
                            Text("看见你的情绪节律与写作足迹")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(palette.secondaryText)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 6)

                    // v2.0 Wrapped Review Hero Banner
                    Button {
                        Haptics.medium(enabled: store.hapticsEnabled)
                        showingWrapped = true
                    } label: {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color.white.opacity(0.22))
                                    .frame(width: 48, height: 48)
                                Image(systemName: "sparkles.rectangle.stack.fill")
                                    .font(.system(size: 21, weight: .semibold))
                                    .foregroundColor(.white)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text("查看我的拾光回顾")
                                    .font(.system(size: 16, weight: .bold, design: .serif))
                                    .foregroundColor(.white)
                                Text("本月与年度故事报告 · 一键生成长图海报")
                                    .font(.system(size: 12))
                                    .foregroundColor(.white.opacity(0.88))
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                        }
                        .padding(16)
                        .background(palette.heroGradient)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .shadow(color: palette.accent.opacity(0.28), radius: 12, x: 0, y: 6)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 16)

                    // Weekly Goal Ring Hero Card
                    weeklyGoalCard
                        .padding(.horizontal, 16)

                    // Milestone KPI grid
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        statCard(title: "总日记数", value: "\(store.activeEntries.count)", unit: "篇", icon: "text.book.closed.fill", color: palette.accent)
                        statCard(title: "累计字数", value: formattedCount(store.totalWords), unit: "字", icon: "pencil.and.outline", color: Color(hex: "#2F7D6D"))
                        statCard(title: "最长连写", value: "\(store.longestStreak)", unit: "天", icon: "trophy.fill", color: Color(hex: "#F59E0B"))
                        statCard(title: "影像与语音", value: "\(store.totalPhotos + store.totalAudioCount)", unit: "份", icon: "photo.stack.fill", color: Color(hex: "#8B5CF6"))
                    }
                    .padding(.horizontal, 16)

                    // Writing activity bar chart
                    writingVolumeChartCard
                        .padding(.horizontal, 16)

                    // 12-week GitHub-style heatmap
                    heatmapCard
                        .padding(.horizontal, 16)

                    // Mood Distribution Donut
                    if !store.moodDistribution.isEmpty {
                        moodDonutCard
                            .padding(.horizontal, 16)
                    }

                    // Mood Trend Line/Area Chart
                    if trendPoints.count >= 2 {
                        moodTrendCard
                            .padding(.horizontal, 16)
                    }

                    // Tag Leaderboard
                    if !store.tagRanking.isEmpty {
                        tagRankingCard
                            .padding(.horizontal, 16)
                    }

                    Color.clear.frame(height: 92)
                }
            }
            .background(AmbientBackgroundView())
            .navigationBarHidden(true)
            .sheet(isPresented: $showingWrapped) {
                WrappedReviewSheet()
            }
        }
    }

    private var weeklyGoalCard: some View {
        HStack(spacing: 18) {
            ZStack {
                Circle()
                    .stroke(palette.accent.opacity(0.16), lineWidth: 11)
                    .frame(width: 82, height: 82)
                Circle()
                    .trim(from: 0, to: weeklyProgress)
                    .stroke(
                        palette.heroGradient,
                        style: StrokeStyle(lineWidth: 11, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 82, height: 82)
                    .animation(.spring(response: 0.6), value: weeklyProgress)

                VStack(spacing: 0) {
                    Text("\(store.entriesThisWeek)/\(store.settings.weeklyGoalEntries)")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(palette.primaryText)
                    Text("本周")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(palette.secondaryText)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "flame.fill")
                        .foregroundColor(Color(hex: "#F59E0B"))
                    Text("已连续写作 \(store.currentStreak) 天")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(palette.primaryText)
                }
                Text(weeklyProgress >= 1.0
                     ? "太棒了！本周写作目标已达成 🎉"
                     : "距离本周目标还差 \(max(0, store.settings.weeklyGoalEntries - store.entriesThisWeek)) 篇，继续保持这份温柔的节奏。")
                    .font(.system(size: 13))
                    .foregroundColor(palette.secondaryText)
                    .lineSpacing(3)
            }
            Spacer(minLength: 0)
        }
        .editorialCard(padding: 18, cornerRadius: 22)
    }

    private func statCard(title: String, value: String, unit: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(color.opacity(0.14))
                        .frame(width: 34, height: 34)
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(color)
                }
                Spacer()
            }
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundColor(palette.primaryText)
                Text(unit)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(palette.secondaryText)
            }
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(palette.secondaryText)
        }
        .editorialCard(padding: 14, cornerRadius: 18)
    }

    private var writingVolumeChartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("写作活跃度")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(palette.primaryText)
                Spacer()
                Picker("时间范围", selection: $chartRangeDays) {
                    Text("14天").tag(14)
                    Text("30天").tag(30)
                }
                .pickerStyle(.segmented)
                .frame(width: 112)
            }

            Chart(dailyStats) { item in
                BarMark(
                    x: .value("日期", item.date, unit: .day),
                    y: .value("字数", item.wordCount)
                )
                .foregroundStyle(palette.heroGradient)
                .cornerRadius(4)
            }
            .chartYAxis {
                AxisMarks(position: .leading) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                        .foregroundStyle(palette.border)
                    AxisValueLabel()
                        .foregroundStyle(palette.secondaryText)
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: chartRangeDays == 14 ? 3 : 6)) { _ in
                    AxisValueLabel(format: .dateTime.month().day())
                        .foregroundStyle(palette.secondaryText)
                }
            }
            .frame(height: 175)
        }
        .editorialCard(padding: 16, cornerRadius: 22)
    }

    private var heatmapCard: some View {
        let weeks = store.heatmapDays(weeks: 12)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("近 12 周打卡热力图")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(palette.primaryText)
                Spacer()
                HStack(spacing: 4) {
                    Text("少").font(.system(size: 10)).foregroundColor(palette.secondaryText)
                    ForEach([0.12, 0.35, 0.65, 1.0], id: \.self) { opacity in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(palette.accent.opacity(opacity))
                            .frame(width: 10, height: 10)
                    }
                    Text("多").font(.system(size: 10)).foregroundColor(palette.secondaryText)
                }
            }

            HStack(spacing: 5) {
                ForEach(Array(weeks.enumerated()), id: \.offset) { _, column in
                    VStack(spacing: 5) {
                        ForEach(column) { day in
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(heatmapColor(for: day))
                                .frame(maxWidth: .infinity)
                                .aspectRatio(1, contentMode: .fit)
                        }
                    }
                }
            }
        }
        .editorialCard(padding: 16, cornerRadius: 22)
    }

    private func heatmapColor(for day: HeatmapDay) -> Color {
        if day.isFuture { return palette.surfaceElevated.opacity(0.35) }
        switch day.count {
        case 0: return palette.surfaceElevated
        case 1: return palette.accent.opacity(0.45)
        case 2: return palette.accent.opacity(0.75)
        default: return palette.accent
        }
    }

    private var moodDonutCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("情绪分布")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(palette.primaryText)
                Spacer()
                Text(String(format: "平均指数 %.1f / 5.0", store.averageMoodScore))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(palette.secondaryText)
            }

            HStack(spacing: 18) {
                Chart(store.moodDistribution) { item in
                    SectorMark(
                        angle: .value("次数", item.count),
                        innerRadius: .ratio(0.62),
                        angularInset: 2
                    )
                    .foregroundStyle(item.mood.color)
                    .cornerRadius(4)
                }
                .frame(width: 140, height: 140)

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(store.moodDistribution.prefix(5)) { item in
                        HStack(spacing: 8) {
                            Circle()
                                .fill(item.mood.color)
                                .frame(width: 8, height: 8)
                            Text("\(item.mood.emoji) \(item.mood.label)")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(palette.primaryText)
                            Spacer()
                            Text("\(item.count) 篇")
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundColor(palette.secondaryText)
                        }
                    }
                }
            }
        }
        .editorialCard(padding: 16, cornerRadius: 22)
    }

    private var moodTrendCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("近 30 天心情曲线")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(palette.primaryText)

            Chart(trendPoints) { pt in
                AreaMark(
                    x: .value("日期", pt.date),
                    y: .value("指数", pt.score)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [palette.accent.opacity(0.28), palette.accent.opacity(0.02)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .interpolationMethod(.catmullRom)

                LineMark(
                    x: .value("日期", pt.date),
                    y: .value("指数", pt.score)
                )
                .foregroundStyle(palette.accent)
                .lineStyle(StrokeStyle(lineWidth: 2.5))
                .interpolationMethod(.catmullRom)

                PointMark(
                    x: .value("日期", pt.date),
                    y: .value("指数", pt.score)
                )
                .foregroundStyle(pt.mood.color)
                .symbolSize(48)
            }
            .chartYScale(domain: 1...5.3)
            .chartYAxis {
                AxisMarks(values: [1, 2, 3, 4, 5]) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                        .foregroundStyle(palette.border)
                    AxisValueLabel {
                        if let v = value.as(Int.self) {
                            let label: String = v == 5 ? "愉悦" : (v == 3 ? "平淡" : (v == 1 ? "低落" : ""))
                            Text(label).font(.system(size: 10)).foregroundColor(palette.secondaryText)
                        }
                    }
                }
            }
            .frame(height: 170)
        }
        .editorialCard(padding: 16, cornerRadius: 22)
    }

    private var tagRankingCard: some View {
        let topTags = Array(store.tagRanking.prefix(8))
        let maxCount = Double(topTags.first?.count ?? 1)
        return VStack(alignment: .leading, spacing: 12) {
            Text("常用标签")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(palette.primaryText)

            VStack(spacing: 10) {
                ForEach(topTags) { stat in
                    HStack(spacing: 10) {
                        Text("#\(stat.tag)")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(palette.primaryText)
                            .frame(width: 76, alignment: .leading)
                            .lineLimit(1)

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(palette.surfaceElevated)
                                Capsule()
                                    .fill(palette.heroGradient)
                                    .frame(width: geo.size.width * max(0.1, Double(stat.count) / maxCount))
                            }
                        }
                        .frame(height: 10)

                        Text("\(stat.count)")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(palette.secondaryText)
                            .frame(width: 24, alignment: .trailing)
                    }
                }
            }
        }
        .editorialCard(padding: 16, cornerRadius: 22)
    }

    private func formattedCount(_ num: Int) -> String {
        if num >= 10000 {
            return String(format: "%.1fw", Double(num) / 10000.0)
        }
        return "\(num)"
    }
}
