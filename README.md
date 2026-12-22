# 拾光日记 (ShiGuang Diary)

一款界面温润雅致、功能丰富的原生 **SwiftUI** iOS 日记应用（iOS 17+），并通过 **GitHub Actions** 在 macOS 上自动编译生成未签名 `.ipa` 安装包。

## ✨ 主要功能

- **精美杂志感界面**：内置 5 套精选配色主题（晨曦暖纸 / 静谧森林 / 暮光鸢尾 / 海盐微蓝 / 极简墨黑），支持浅色 / 深色 / 跟随系统切换，以及无衬线 / 文学衬线 / 温润圆体字体与字号调节。
- **富文本 & 多媒体写作器**：
  - 实时字数与阅读时长统计
  - 快捷 Markdown 工具栏（标题、加粗、引用、可勾选待办清单、列表、分割线、时间戳）
  - 内置 6 套精选写作模板（每日感恩 / 睡前复盘 / 旅行游记 / 阅读笔记 / 灵感速记 / 情绪树洞）
  - 每日灵感提问库一键插入
  - 多图相册导入（`PhotosPicker`）与相机直拍，本地压缩存储与全屏缩放灯箱
  - 原生 AAC 语音备忘录录制与回放（含实时声波动画）
  - 情绪标签（8 种情绪 + 1–5 情绪强度）、天气标记、自定义时间与地点定位（自动逆地理编码 / 手动输入）
  - 多笔记本分类与自定义 `#标签` 管理
- **情绪日历 & 往年今日**：
  - 自定义月历视图，每日以对应情绪色点直观呈现
  - 一键「补写这天」或回看「往年今日」回忆
- **洞察与统计（Swift Charts）**：
  - 每周写作目标进度环、连续写作天数与最长纪录
  - 近 14 / 30 天写作活跃柱状图
  - 近 12 周打卡热力图
  - 情绪分布环形图与近 30 天心情走势曲线
  - 常用标签排行榜
- **隐私安全与数据主权**：
  - 所有数据仅存储在本地沙盒（启用 `.completeFileProtection` 文件保护）
  - 支持 **Face ID / Touch ID** 生物识别解锁 + **4 位数字密码**（SHA-256 哈希存储）
  - 后台切换隐私模糊遮罩
  - 每日定时写作提醒（本地推送）
  - 支持一键生成 **3 套风格精美长图分享海报**（暖纸信笺 / 暮光暗夜 / 杂志留白）
  - 支持导出 **PDF**、**Markdown** 合集、以及 **JSON 完整备份与恢复导入**

## 📦 下载与安装 IPA

1. 前往仓库的 [Releases](../../releases) 或 **Actions → Build iOS IPA** 下载 `ShiGuangDiary.ipa`。
2. 本安装包为 **未签名 IPA**，请使用以下任意工具安装到 iPhone / iPad：
   - **AltStore / SideStore**（免费 Apple ID 自签）
   - **Sideloadly**（Windows / macOS 自签）
   - **TrollStore / Feather / ESign**（需设备环境或个人证书）
3. 如需使用 Xcode 直接运行编译，可先安装 XcodeGen 后执行：
   ```bash
   brew install xcodegen
   xcodegen generate
   open ShiGuangDiary.xcodeproj
   ```

## 🛠 技术栈

- **语言与框架**：Swift 5.9、SwiftUI、Swift Charts、PhotosUI、AVFoundation、CoreLocation、LocalAuthentication、UserNotifications、CryptoKit
- **工程生成**：XcodeGen (`project.yml`)
- **CI/CD**：GitHub Actions (`macos-latest`) 自动归档打包 IPA 并发布 Release
