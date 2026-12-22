import Foundation

enum SampleData {
    static let templates: [WritingTemplate] = [
        WritingTemplate(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222201")!,
            name: "每日感恩",
            icon: "heart.text.square.fill",
            colorHex: "#E86A5E",
            summary: "记录三件让你心怀暖意的小事",
            defaultTitle: "今日值得感恩的小事",
            body: """
            ## 今天让我微笑的瞬间
            1. 
            2. 
            3. 

            ## 我想感谢的人
            > 

            ## 给明天的一句温柔提醒
            """,
            suggestedMood: .grateful,
            suggestedTags: ["感恩", "日常"],
            isBuiltIn: true
        ),
        WritingTemplate(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222202")!,
            name: "睡前复盘",
            icon: "moon.stars.fill",
            colorHex: "#6D5B97",
            summary: "整理一天的收获、遗憾与明日重心",
            defaultTitle: "晚安复盘",
            body: """
            ## 今日高光时刻
            - 

            ## 学到或觉察到的一件事
            - 

            ## 明日最重要的三件事
            - [ ] 
            - [ ] 
            - [ ] 

            ## 此刻的心情总结
            """,
            suggestedMood: .calm,
            suggestedTags: ["复盘", "晚安"],
            isBuiltIn: true
        ),
        WritingTemplate(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222203")!,
            name: "旅行游记",
            icon: "airplane",
            colorHex: "#2F7D6D",
            summary: "留住风景、味道与路上的故事",
            defaultTitle: "旅途记忆",
            body: """
            **今日路线**：

            ## 最难忘的风景
            

            ## 味蕾上的惊喜
            

            ## 路上遇见的人或细节
            > 
            """,
            suggestedMood: .joyful,
            suggestedTags: ["旅行", "风景"],
            isBuiltIn: true
        ),
        WritingTemplate(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222204")!,
            name: "阅读笔记",
            icon: "book.closed.fill",
            colorHex: "#3B70A2",
            summary: "摘录触动心灵的句子与思考",
            defaultTitle: "读《》有感",
            body: """
            **书名 / 作者**：

            ## 触动我的一句话
            > 

            ## 我的理解与共鸣
            

            ## 可以应用到生活中的启发
            - 
            """,
            suggestedMood: .inspired,
            suggestedTags: ["阅读", "思考"],
            isBuiltIn: true
        ),
        WritingTemplate(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222205")!,
            name: "灵感速记",
            icon: "lightbulb.fill",
            colorHex: "#D49B35",
            summary: "随时捕捉转瞬即逝的创意火花",
            defaultTitle: "灵光一闪",
            body: """
            ## 核心想法
            

            ## 为什么它让我兴奋
            

            ## 下一步小实验
            - [ ] 
            """,
            suggestedMood: .inspired,
            suggestedTags: ["灵感", "创意"],
            isBuiltIn: true
        ),
        WritingTemplate(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222206")!,
            name: "情绪树洞",
            icon: "cloud.rain.fill",
            colorHex: "#6366F1",
            summary: "安心放下焦虑与疲惫，与自己和解",
            defaultTitle: "给情绪一个出口",
            body: """
            ## 此刻盘旋在心头的事
            

            ## 如果好朋友遇到同样情况，我会对他说
            > 

            ## 我现在能做的一件照顾自己的小事
            - [ ] 
            """,
            suggestedMood: .anxious,
            suggestedTags: ["树洞", "自我关怀"],
            isBuiltIn: true
        )
    ]

    static let dailyPrompts: [DailyPrompt] = [
        DailyPrompt(id: 1, category: "生活碎片", question: "今天有没有哪一个不起眼的小画面，突然让你觉得生活很可爱？", icon: "sparkles"),
        DailyPrompt(id: 2, category: "感恩时刻", question: "如果今天只允许你保留一段 10 分钟的回忆，你会选哪一段？", icon: "heart.fill"),
        DailyPrompt(id: 3, category: "自我对话", question: "最近的你，最需要别人对你说的一句鼓励是什么？试着写给自己。", icon: "bubble.left.and.text.bubble.right.fill"),
        DailyPrompt(id: 4, category: "感官记忆", question: "描述今天你闻到的最特别的味道，或者听到的最舒服的声音。", icon: "waveform"),
        DailyPrompt(id: 5, category: "慢下来", question: "如果明天多出完全属于自己的两个小时，你最想怎么度过？", icon: "cup.and.saucer.fill"),
        DailyPrompt(id: 6, category: "成长觉察", question: "和半年前的自己相比，你在哪一件小事上变得更从容了？", icon: "leaf.fill"),
        DailyPrompt(id: 7, category: "温柔连接", question: "最近一次发自内心的大笑，是和谁一起、因为什么？", icon: "sun.max.fill"),
        DailyPrompt(id: 8, category: "未来信件", question: "给三个月后的自己留一个小问题或小愿望吧。", icon: "envelope.fill"),
        DailyPrompt(id: 9, category: "能量来源", question: "最近是什么悄悄消耗了你的精力，又是什么在帮你回血？", icon: "bolt.heart.fill"),
        DailyPrompt(id: 10, category: "城市观察", question: "今天路上遇到的天空、灯光或行人的表情，是什么颜色的？", icon: "cloud.sun.fill"),
        DailyPrompt(id: 11, category: "微小进步", question: "今天有没有哪一件小小的事情，是你比昨天做得更好的一步？", icon: "chart.line.uptrend.xyaxis"),
        DailyPrompt(id: 12, category: "心动歌单", question: "如果为今天配一首背景音乐，你会选哪首歌，为什么？", icon: "music.note")
    ]

    static func promptOfTheDay(for date: Date = Date()) -> DailyPrompt {
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        return dailyPrompts[(dayOfYear - 1) % dailyPrompts.count]
    }

    static func makeSampleEntries() -> [DiaryEntry] {
        let cal = Calendar.current
        let now = Date()
        func daysAgo(_ days: Int, hour: Int = 21, minute: Int = 15) -> Date {
            let base = cal.date(byAdding: .day, value: -days, to: now) ?? now
            return cal.date(bySettingHour: hour, minute: minute, second: 0, of: base) ?? base
        }

        let oneYearAgo = cal.date(byAdding: .year, value: -1, to: now) ?? daysAgo(365)
        let thirtyDaysLater = cal.date(byAdding: .day, value: 30, to: now) ?? now

        return [
            DiaryEntry(
                title: "午后日光与一杯手冲桂花拿铁",
                content: """
                推开街角那家老咖啡馆的木门，风铃轻响了一声。窗边的座位正好落进一块斜斜的午后阳光，杯壁上浮着一层细腻的奶泡，桂花香气若隐若现。

                这周其实忙得连抬头看天空的时间都不多，但在键盘停下来、捧起温热杯子的那一刻，心里突然安静了。

                > 慢下来并不是浪费时间，而是把注意力重新归还给正在发生的生活。

                ## 今日小确幸
                - 听到了喜欢的那首爵士钢琴曲
                - 读完了搁置已久的半章散文
                - [x] 傍晚去河边走了三公里
                - [x] 回家煮了一锅番茄牛肉面
                """,
                date: daysAgo(0, hour: 17, minute: 40),
                updatedAt: daysAgo(0, hour: 17, minute: 40),
                mood: .calm,
                moodIntensity: 4,
                weather: .partlyCloudy,
                notebookId: Notebook.defaultLifeId,
                tags: ["咖啡", "小确幸", "慢生活"],
                location: DiaryLocation(name: "静安区 · 愚园路", latitude: nil, longitude: nil),
                isFavorite: true,
                isPinned: true
            ),
            DiaryEntry(
                title: "写给 30 天后的自己：愿你依旧从容",
                content: """
                你好呀，一个月后的自己！

                当你拆开这封时光胶囊的时候，希望这阵子让你悬着心的事情已经有了温柔的答案。无论结果如何，请记得给自己一个拥抱——你已经做得足够好了。

                到时候别忘了去吃一顿喜欢的晚餐，再写下这 30 天最让你骄傲的一件小事吧。
                """,
                date: daysAgo(0, hour: 10, minute: 20),
                updatedAt: daysAgo(0, hour: 10, minute: 20),
                mood: .grateful,
                moodIntensity: 5,
                weather: .sunny,
                notebookId: Notebook.defaultReflectionId,
                tags: ["时光胶囊", "未来"],
                isFavorite: false,
                unlockDate: thirtyDaysLater
            ),
            DiaryEntry(
                title: "海风吹散了积累一周的疲惫",
                content: """
                傍晚赶在日落前抵达海边，天边像打翻了橘子汽水和玫瑰果汁，一层一层慢慢褪成深蓝。脱掉鞋踩在微凉的细沙上，海浪涌过来又退回去，把脚印轻轻抹平。

                拍了好几张天空和远方灯塔的剪影，回来翻看时，仿佛又能听见那阵带着咸味的风声。

                - **同行**：最好的朋友
                - **歌单**：《City of Stars》
                - **想记住的感觉**：自由、辽阔、此刻刚刚好
                """,
                date: daysAgo(1, hour: 20, minute: 10),
                updatedAt: daysAgo(1, hour: 20, minute: 10),
                mood: .joyful,
                moodIntensity: 5,
                weather: .sunny,
                notebookId: Notebook.defaultTravelId,
                tags: ["海边", "日落", "旅行"],
                location: DiaryLocation(name: "黄金海岸 · 观景台", latitude: nil, longitude: nil),
                isFavorite: true
            ),
            DiaryEntry(
                title: "晚安复盘：把焦虑拆成可以做的小事",
                content: """
                上午对着一堆待办事项有些发怵，越想越觉得千头万绪。后来试着在纸上划掉所有“下周再说”的任务，只留下今天真正能推进一步的两件。

                做完第一件之后，紧绷的肩膀居然自然松了下来。原来打败内耗的最好办法，不是等状态完美，而是先迈出最小的那一步。

                ## 明日计划
                - [ ] 早起 15 分钟拉伸与深呼吸
                - [ ] 完成项目文档初稿
                - [ ] 晚饭后联系爸妈打个视频
                """,
                date: daysAgo(2, hour: 22, minute: 30),
                updatedAt: daysAgo(2, hour: 22, minute: 30),
                mood: .grateful,
                moodIntensity: 4,
                weather: .windy,
                notebookId: Notebook.defaultReflectionId,
                tags: ["复盘", "晚安", "自律"],
                isFavorite: false
            ),
            DiaryEntry(
                title: "读《瓦尔登湖》摘录与一点思考",
                content: """
                > 我步入丛林，因为我希望生活得有意义，我希望活得深刻，并汲取生命中所有的精华。

                合上书的瞬间，窗外正好飘起了细雨。雨滴敲打玻璃窗的声音很有节奏感，像时间在轻声提醒我们：真正的丰盈往往来自做减法。

                最近也在整理房间和电子设备，删掉很久不用的 App，留下真正滋养自己的工具与习惯。感觉心里也跟着明亮了许多。
                """,
                date: daysAgo(4, hour: 21, minute: 5),
                updatedAt: daysAgo(4, hour: 21, minute: 5),
                mood: .inspired,
                moodIntensity: 4,
                weather: .rainy,
                notebookId: Notebook.defaultInspirationId,
                tags: ["阅读", "灵感", "极简"],
                isFavorite: true
            ),
            DiaryEntry(
                title: "有点阴天，但还是允许自己慢半拍",
                content: """
                睡得不太沉，早上起来脑袋有些昏沉。一整天效率都不算高，中间一度想责怪自己怎么这么拖延。

                但转念一想，人也不是永动机呀，就像天气会有晴朗也会有阴雨。今天早点关灯、泡一杯洋甘菊茶，好好补个觉，就是最重要的功课。
                """,
                date: daysAgo(6, hour: 21, minute: 45),
                updatedAt: daysAgo(6, hour: 21, minute: 45),
                mood: .tired,
                moodIntensity: 2,
                weather: .cloudy,
                notebookId: Notebook.defaultReflectionId,
                tags: ["树洞", "自我关怀"]
            ),
            DiaryEntry(
                title: "写下新的愿望清单，期待下一个春天",
                content: """
                整理抽屉翻出旧明信片，上面写着“愿你永远保有好奇与温柔”。决定重新养成写日记的习惯，不用追求华丽的辞藻，哪怕每天只有三句话，也是给未来自己的一封时间胶囊。

                - 学会做三道拿手菜
                - 独自去一座没去过的海边小城
                - 坚持记录 100 篇拾光日记
                """,
                date: daysAgo(9, hour: 19, minute: 20),
                updatedAt: daysAgo(9, hour: 19, minute: 20),
                mood: .inspired,
                moodIntensity: 5,
                weather: .partlyCloudy,
                notebookId: Notebook.defaultInspirationId,
                tags: ["愿望", "习惯", "感恩"]
            ),
            DiaryEntry(
                title: "去年的今天：第一场冬雨与热栗子",
                content: """
                去年的今天街头突然降温，下着细细的冷雨。路过炒栗子摊时买了一小袋热腾腾的糖炒板栗，捧在手心里一路暖到了家。

                一年过去，很多曾经担心的事都已云淡风轻，希望现在的你依然记得那份简单而滚烫的快乐。
                """,
                date: oneYearAgo,
                updatedAt: oneYearAgo,
                mood: .grateful,
                moodIntensity: 4,
                weather: .rainy,
                notebookId: Notebook.defaultLifeId,
                tags: ["回忆", "冬天", "小确幸"],
                location: DiaryLocation(name: "梧桐大道", latitude: nil, longitude: nil),
                isFavorite: true
            )
        ]
    }
}
