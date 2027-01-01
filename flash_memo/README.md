# FlashMemo — 单词闪卡学习应用

基于 Flutter 的本地优先单词记忆工具：SM-2 间隔重复算法驱动闪卡学习，内置 5.8 万条离线词典，支持 Android / iOS / Windows / macOS。所有学习数据保存在本地 SQLite，无需账号与网络。

## 功能特性

**核心学习**
- 3D 翻转闪卡，正面单词 + 音标，背面释义 + 例句
- SM-2 间隔重复调度，4 档评级（完全不会 / 模糊 / 记得 / 完美）
- 学习计划：每日目标、单词本选择、CEFR 等级与难度过滤、词典自动导入
- 暂停恢复：中途退出保存进度，下次可继续或重新开始
- 快速复习（随机抽词、不记录数据）、TTS 朗读（英式 / 美式 / 同时）

**单词本与词典**
- 单词本 CRUD、单词增删改、标星、笔记、标签、难度标记
- 批量添加（多行输入、词典自动补全、去重）
- 内置词典前缀搜索、搜索历史、长按加入单词本
- **数据管理**（我的 → 数据管理）：CSV 导入导出、JSON 全量备份与恢复

**数据与统计**
- 打卡日历、7/30 天学习趋势、掌握度分布、学习时长、遗忘曲线
- 学习报告图片生成与分享

**个性化与系统**
- 明 / 暗 / 跟随系统主题、5 种强调色、基础 / 华丽动画风格
- 5 个成就、连续打卡与里程碑提示
- 每日本地通知提醒（可设时间）

## 技术栈

| 项 | 值 |
|---|---|
| Flutter | 3.41.9 / Dart 3.11.5（`environment.sdk: ^3.5.4`） |
| 状态管理 | flutter_riverpod |
| 本地数据库 | sqflite / sqflite_common_ffi（桌面端） |
| 架构 | `core` / `data` / `domain` / `presentation` 分层 |
| 主要依赖 | fl_chart、flutter_tts、flutter_local_notifications、file_picker、file_saver、csv、screenshot、share_plus |

## 运行

```bash
cd flash_memo
flutter pub get
flutter run
```

> 本机 Flutter SDK 位于 `S:\code-soft\flutter`。若 `flutter` 命令长时间挂起，是 SDK 默认联网检查版本（`git fetch --tags`）在当前网络下阻塞；把**全局参数放在子命令之前**即可：
>
> ```bash
> flutter.bat --no-version-check --suppress-analytics pub get --offline
> flutter.bat --no-version-check --suppress-analytics build windows --no-pub
> ```
>
> `--no-version-check` 放在子命令后面不生效。

**Windows 桌面端约定**：刻意保持手机竖屏比例与布局——初始窗口 420×780、最小尺寸同为 420×780（`windows/runner/main.cpp`、`win32_window.cpp`），`app.dart` 对 Windows 做 0.9 缩放。**不要改成宽屏响应式布局**，所有页面与弹窗都按手机宽度设计。

各平台构建：

```bash
flutter build apk          # Android
flutter build ios          # iOS
flutter build windows      # Windows
flutter build macos        # macOS
```

## 数据说明

- **用户数据**：`app.db`，当前 **v19**，8 张表（`decks`、`words`、`reviews`、`study_logs`、`achievements`、`settings`、`user_word_meta`、`sqlite_sequence`）；迁移链 v1 → v19 见 `lib/data/database/app_database.dart`，结构见 `docs/db_schema.sql`
- **内置词典**：`assets/dictionary.db` 58,038 条（含 8,028 条词组，CEFR A1–C1），只读
- **默认词库**：`assets/data/default_words.json` 3,271 条
- 桌面端数据库路径为系统「文档」目录下的 `app.db`

## 目录结构

```
flash_memo/
├── lib/
│   ├── core/          常量、主题、工具类
│   ├── data/          数据库、模型、仓库、CSV 工具
│   ├── domain/        SM-2、成就、通知、数据导入导出等服务
│   ├── presentation/  页面与组件
│   ├── app.dart       应用入口（主题、locale、桌面缩放）
│   └── main.dart      初始化
├── assets/            词典数据库、默认词库、图片
├── docs/              路线图、数据库结构、设计文档
└── test/              测试
```

## 文档与已知问题

- 功能路线图与 UI 打磨计划：`docs/roadmap.md`
- 数据库结构：`docs/db_schema.sql`
- 当前已知短板：分级释义与例句内容尚未真正分级（三档内容相同）、词库音标/例句有缺失、国际化仅完成框架（UI 文案为中文硬编码）、测试覆盖较少、`withOpacity` 等废弃 API 待批量替换。

详见 `docs/roadmap.md` 的「技术债务」章节。
