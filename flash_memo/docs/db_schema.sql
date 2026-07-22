-- FlashMemo 数据库结构文档
-- 版本: 1.0.0
-- 更新日期: 2026-07-22

-- ========================================================
-- 表关系概要
-- ========================================================
-- app.db (用户数据)
--   decks (1) ───< words (N)
--   words (1) ───< reviews (1, 一对一)
--   decks (1) ───< study_logs (N)
-- dictionary.db (只读词典)
--   dict (独立表，用于单词查询)

-- ========================================================
-- dictionary.db 表结构
-- ========================================================

-- dict
-- 作用: 存放从ECDICT提取的常用单词数据，供用户添加单词时查询
-- 关联: 无
CREATE TABLE dict (
    id INTEGER PRIMARY KEY AUTOINCREMENT,   -- 主键，自增
    word TEXT NOT NULL UNIQUE,              -- 单词
    phonetic TEXT,                          -- 音标（IPA格式）
    definition TEXT,                        -- 英文释义
    translation TEXT,                       -- 中文释义
    example TEXT,                           -- 例句
    frequency INTEGER,                      -- 词频排名，越小越常用
    create_time TEXT,                       -- 记录创建时间
    update_time TEXT                        -- 记录更新时间
);

-- ========================================================
-- app.db 表结构
-- ========================================================

-- decks
-- 作用: 存储用户创建的单词本
-- 关联: words(deck_id)
CREATE TABLE decks (
    id INTEGER PRIMARY KEY AUTOINCREMENT,   -- 主键，自增
    name TEXT NOT NULL,                     -- 单词本名称
    description TEXT,                       -- 单词本描述
    color INTEGER DEFAULT 0,                -- 主题色
    is_default INTEGER DEFAULT 0,           -- 是否为默认单词本：0否 1是
    word_count INTEGER DEFAULT 0,           -- 单词数量（冗余字段，避免频繁COUNT）
    create_time TEXT,                       -- 创建时间
    update_time TEXT                        -- 更新时间
);

-- words
-- 作用: 存储单词本中的单词
-- 关联: decks(deck_id), reviews(word_id)
CREATE TABLE words (
    id INTEGER PRIMARY KEY AUTOINCREMENT,   -- 主键，自增
    deck_id INTEGER NOT NULL,               -- 所属单词本ID
    term TEXT NOT NULL,                     -- 单词/词组
    phonetic TEXT,                          -- 音标
    definition TEXT NOT NULL,               -- 释义
    example_sentence TEXT,                  -- 例句
    source INTEGER DEFAULT 0,               -- 来源：0手动输入 1从词典导入
    create_time TEXT,                       -- 创建时间
    update_time TEXT,                       -- 更新时间
    FOREIGN KEY (deck_id) REFERENCES decks(id)
);

-- reviews
-- 作用: SM-2算法核心表，记录每个单词的复习状态
-- 关联: words(word_id)
CREATE TABLE reviews (
    id INTEGER PRIMARY KEY AUTOINCREMENT,   -- 主键，自增
    word_id INTEGER NOT NULL UNIQUE,        -- 关联单词ID
    interval INTEGER DEFAULT 0,             -- 当前间隔天数
    repetitions INTEGER DEFAULT 0,          -- 连续正确次数
    ease_factor REAL DEFAULT 2.5,           -- 简易度系数
    next_review_time TEXT,                  -- 下次复习时间
    last_review_time TEXT,                  -- 上次复习时间
    status TEXT DEFAULT 'new',              -- 状态：new/learning/review/relearn
    create_time TEXT,                       -- 创建时间
    update_time TEXT,                       -- 更新时间
    FOREIGN KEY (word_id) REFERENCES words(id)
);

-- study_logs
-- 作用: 记录每日学习数据，用于统计和打卡
-- 关联: decks(deck_id)
CREATE TABLE study_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,   -- 主键，自增
    study_date TEXT NOT NULL,               -- 学习日期，格式YYYY-MM-DD
    deck_id INTEGER,                        -- 关联单词本ID
    words_new INTEGER DEFAULT 0,            -- 新学单词数
    words_reviewed INTEGER DEFAULT 0,       -- 复习单词数
    duration_seconds INTEGER DEFAULT 0,     -- 学习时长（秒）
    create_time TEXT,                       -- 创建时间
    update_time TEXT,                       -- 更新时间
    FOREIGN KEY (deck_id) REFERENCES decks(id)
);

-- achievements
-- 作用: 存储成就定义及解锁状态
-- 关联: 无
CREATE TABLE achievements (
    id INTEGER PRIMARY KEY AUTOINCREMENT,   -- 主键，自增
    achievement_key TEXT NOT NULL UNIQUE,   -- 成就唯一标识
    title TEXT NOT NULL,                    -- 成就标题
    description TEXT,                       -- 成就描述
    icon TEXT,                              -- 图标名称
    unlocked_time TEXT,                     -- 解锁时间
    create_time TEXT,                       -- 创建时间
    update_time TEXT                        -- 更新时间
);

-- settings
-- 作用: 存储用户配置，包含默认设置数据
-- 关联: 无
CREATE TABLE settings (
    id INTEGER PRIMARY KEY AUTOINCREMENT,   -- 主键，自增
    setting_key TEXT NOT NULL UNIQUE,       -- 设置项键名
    setting_value TEXT,                     -- 设置项值
    default_value TEXT,                     -- 默认值（恢复默认时使用）
    description TEXT,                       -- 设置项说明
    create_time TEXT,                       -- 创建时间
    update_time TEXT                        -- 更新时间
);

-- 插入默认设置数据
INSERT INTO settings (setting_key, setting_value, default_value, description) VALUES
('theme_mode', 'system', 'system', '主题模式：light/dark/system'),
('accent_color', 'blue', 'blue', '强调色'),
('animation_style', 'basic', 'basic', '动画风格：basic基础/fancy华丽'),
('daily_new_words', '10', '10', '每日新词目标'),
('daily_review_limit', '50', '50', '每日复习上限'),
('notification_time', '20:00', '20:00', '每日提醒时间'),
('notification_enabled', '1', '1', '是否开启通知：0/1');

-- ========================================================
-- 变更记录
-- ========================================================
-- 2026-07-22 v1.0.0
--   初始创建所有表结构
--   创建 dict 表用于内置词典查询
--   创建 decks, words, reviews, study_logs, achievements, settings 表
--   插入默认设置数据和默认单词本
