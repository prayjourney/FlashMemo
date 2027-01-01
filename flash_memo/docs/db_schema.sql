-- FlashMemo 数据库结构文档
-- 数据库版本 (user_version): 19
-- 应用版本: 1.0.0+1
-- 更新日期: 2027-01-01
-- 依据: lib/data/database/app_database.dart 的 onCreate / _onUpgrade 与运行时 app.db 实际结构
-- 说明: 下列 CREATE 语句描述「全新安装 v19」的最终结构；由旧版本逐级升级而来的数据库，
--       ALTER TABLE 追加的字段位置与之略有差异，reviews 表外键可能仍指向 words_old（v13 迁移遗留）。

-- ========================================================
-- 表关系概要
-- ========================================================
-- app.db (用户数据，可读写，桌面端位于系统「文档」目录)
--   decks (1) ───< words (N)              按 deck_id 归属
--   words (1) ───< reviews (1, 一对一)     按 word_id UNIQUE 关联
--   user_word_meta (term UNIQUE)           与 words 通过 term 逻辑关联，存放跨单词本的用户数据
--   decks (1) ───< study_logs (N)
--   achievements / settings               独立表
--   sqlite_sequence                       SQLite 自增序列内部表
-- dictionary.db (只读内置词典)
--   dict (独立表，供查词与添加单词时补全音标/释义/例句)

-- ========================================================
-- dictionary.db 表结构
-- ========================================================

-- dict
-- 作用: 存放 ECDICT 提取的单词/词组数据，58,038 条（含 8,028 条词组），只读
-- CEFR 分布: a1 1918 / a2 5415 / b1 8866 / b2 15954 / c1 25885（暂无 c2）
CREATE TABLE dict (
    id INTEGER PRIMARY KEY AUTOINCREMENT,   -- 主键，自增
    word TEXT NOT NULL UNIQUE,              -- 单词或词组
    phonetic TEXT,                          -- 英式音标（IPA）
    definition TEXT,                        -- 英文释义
    translation TEXT,                       -- 中文释义
    example TEXT,                           -- 例句
    frequency INTEGER,                      -- 词频排名，越小越常用
    cefr_level TEXT,                        -- CEFR 等级：a1/a2/b1/b2/c1
    tags TEXT,                              -- 分类标签（考试/领域等）
    collins INTEGER,                        -- 柯林斯星级
    oxford INTEGER,                         -- 是否 Oxford 3000 核心词
    create_time TEXT,                       -- 记录创建时间
    update_time TEXT,                       -- 记录更新时间
    phonetic_us TEXT                        -- 美式音标（v2 起补充）
);

-- 数据完整度提示（2027-01-01 核对）：
--   英音音标缺 20.9%、美音缺 18.0%、例句缺 34.5%、英文释义缺 28.2%，
--   tags/collins/oxford 约 76%~94% 为空。

-- ========================================================
-- app.db 表结构（v19 全新安装）
-- ========================================================

-- decks
-- 作用: 存储用户创建的单词本（含系统默认单词本与收藏单词本）
CREATE TABLE decks (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,                     -- 单词本名称
    description TEXT,                       -- 描述
    color INTEGER DEFAULT 0,                -- 主题色索引
    is_default INTEGER DEFAULT 0,           -- 是否默认单词本：0否 1是
    is_system INTEGER DEFAULT 0,            -- 是否系统单词本（v10，不可删除）
    word_count INTEGER DEFAULT 0,           -- 冗余词数，避免频繁 COUNT
    sort_order INTEGER DEFAULT 100,         -- 手动排序序号（v17）
    create_time TEXT,
    update_time TEXT
);

-- words
-- 作用: 存储单词本中的词条；v13 起用户侧数据拆到 user_word_meta，此表只保留词条本体
CREATE TABLE words (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    deck_id INTEGER NOT NULL,               -- 所属单词本ID
    term TEXT NOT NULL,                     -- 单词/词组
    phonetic TEXT,                          -- 英式音标
    phonetic_us TEXT,                       -- 美式音标
    definition TEXT NOT NULL,               -- 释义
    example_sentence TEXT,                  -- 例句（v14 添加；v16 清理冗余，多数词条改由 dict 查询）
    source INTEGER DEFAULT 0,               -- 来源：0手动输入 1从词典导入
    word_difficulty INTEGER DEFAULT 2,      -- CEFR 难度档（v6）
    deleted_at TEXT,                        -- 软删除时间（v13，NULL 表示未删除）
    create_time TEXT,
    update_time TEXT,
    FOREIGN KEY (deck_id) REFERENCES decks(id)
);

-- user_word_meta
-- 作用: 按 term 全局唯一的用户数据（v13 数据架构隔离改造引入）
-- 关联: 与 words 通过 term 逻辑关联，不设外键
CREATE TABLE user_word_meta (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    term TEXT NOT NULL UNIQUE,              -- 单词（全局唯一键）
    note TEXT,                              -- 用户笔记
    tag TEXT,                               -- 标签
    is_starred INTEGER DEFAULT 0,           -- 收藏：0否 1是
    custom_definition TEXT,                 -- 自定义释义
    custom_example TEXT,                    -- 自定义例句
    custom_phonetic TEXT,                   -- 自定义英式音标
    custom_phonetic_us TEXT,                -- 自定义美式音标
    difficulty INTEGER DEFAULT 0,           -- 用户标记难度
    status INTEGER DEFAULT 0,               -- 用户标记掌握状态
    create_time TEXT,
    update_time TEXT
);

-- reviews
-- 作用: SM-2 算法核心表，记录每个词条的复习状态
CREATE TABLE reviews (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    word_id INTEGER NOT NULL UNIQUE,        -- 关联词条ID
    interval INTEGER DEFAULT 0,             -- 当前间隔天数
    repetitions INTEGER DEFAULT 0,          -- 连续正确次数
    ease_factor REAL DEFAULT 2.5,           -- 简易度系数
    next_review_time TEXT,                  -- 下次复习时间（ISO8601）
    last_review_time TEXT,                  -- 上次复习时间
    status TEXT DEFAULT 'new',              -- new/learning/review/relearn
    create_time TEXT,
    update_time TEXT,
    FOREIGN KEY (word_id) REFERENCES words(id)
);

-- study_logs
-- 作用: 记录每日学习数据，用于统计与打卡
CREATE TABLE study_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    study_date TEXT NOT NULL,               -- 学习日期，格式 YYYY-MM-DD
    deck_id INTEGER,
    words_new INTEGER DEFAULT 0,            -- 新学词数
    words_reviewed INTEGER DEFAULT 0,       -- 复习词数
    duration_seconds INTEGER DEFAULT 0,     -- 学习时长（秒）
    create_time TEXT,
    update_time TEXT,
    FOREIGN KEY (deck_id) REFERENCES decks(id)
);

-- achievements
-- 作用: 成就定义与解锁状态；5 个成就的定义在 lib/domain/services/achievement_service.dart
CREATE TABLE achievements (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    achievement_key TEXT NOT NULL UNIQUE,   -- 成就唯一标识，如 first_study
    title TEXT NOT NULL,
    description TEXT,
    icon TEXT,                              -- 图标名称
    unlocked_time TEXT,
    create_time TEXT,
    update_time TEXT
);

-- settings
-- 作用: 键值配置表；除下列默认项外，学习计划、暂停进度、搜索历史等也以 setting_key 形式写入
CREATE TABLE settings (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    setting_key TEXT NOT NULL UNIQUE,
    setting_value TEXT,
    default_value TEXT,                     -- 恢复默认时使用
    description TEXT,
    create_time TEXT,
    update_time TEXT
);

-- sqlite_sequence
-- SQLite 为 AUTOINCREMENT 自动维护，无需手动创建
-- CREATE TABLE sqlite_sequence(name, seq);

-- 默认设置数据（onCreate 时插入，共 9 项）
INSERT INTO settings (setting_key, setting_value, default_value, description) VALUES
('theme_mode', 'system', 'system', '主题模式：light/dark/system'),
('accent_color', 'blue', 'blue', '强调色'),
('animation_style', 'basic', 'basic', '动画风格：basic基础/fancy华丽'),
('daily_new_words', '10', '10', '每日新词目标'),
('daily_review_limit', '50', '50', '每日复习上限'),
('word_difficulty_level', '1', '1', '单词难度：1=初级(A1-A2), 2=中级(B1-B2), 3=高级(C1-C2)'),
('notification_time', '20:00', '20:00', '每日提醒时间'),
('notification_enabled', '1', '1', '是否开启通知：0/1'),
('tts_voice', 'both', 'both', 'TTS语音：uk英式/us美式/both同时显示');

-- 运行期写入的常见 setting_key（不在默认插入列表中）
--   dict_search_history   最近搜索 JSON 数组（上限 30，仅命中结果的明确提交才记录）
--   study_plan_deck_id / study_plan_daily_count / study_plan_difficulty_level
--   study_session_pause   暂停进度 JSON（deckId/wordIds/currentIndex/...）
--   phonetic_bracket      音标是否显示方括号
--   app_theme_mode / app_accent_color

-- 默认数据
--   decks: 「默认单词本」(is_default=1, is_system=1, sort_order=0) 与「收藏单词本」
--   words: 从 assets/data/default_words.json 导入 3,271 条默认词到默认单词本

-- ========================================================
-- 变更记录（v1 → v19，逐级迁移见 app_database.dart 的 _onUpgrade）
-- ========================================================
-- v1     初始建表：decks / words / reviews / study_logs / achievements / settings；
--        创建 dict 表、默认设置、默认单词本与默认单词
-- v2     words 增加 phonetic_us
-- v3     words 增加 is_starred
-- v4     words 增加 note
-- v5     words 增加 tag、difficulty
-- v6     words 增加 word_difficulty（CEFR 难度档）
-- v7     清空默认单词本旧词，重新导入新格式数据
-- v8     重新导入 Oxford 3000 词库
-- v9     更新默认单词本例句，保留复习进度
-- v10    decks 增加 is_system，支持系统单词本
-- v11    创建收藏单词本，迁移已有星标单词
-- v12    收藏单词本改名「我的收藏」
-- v13    数据架构隔离改造：新建 user_word_meta 并迁移用户数据；
--        备份 words_old、重建 words（增加 deleted_at，移除用户字段），更新单词本计数
-- v14    words 增加 example_sentence，补全默认单词本例句
-- v15    从词典为所有缺例句的单词补全例句
-- v16    清理 words.example_sentence 冗余数据，例句改为从 dict 查询
-- v17    decks 增加 sort_order，初始化自建单词本排序
-- v18    收藏单词本改名「收藏单词本」并更新描述
-- v19    增量更新默认单词本：补充词组、刷新词条数据，保留复习进度
-- 2027-01-01  文档同步至 v19；新增数据管理（CSV 导入导出 / JSON 全量备份恢复）与搜索历史净化
