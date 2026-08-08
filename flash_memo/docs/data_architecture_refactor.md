# FlashMemo 数据架构隔离改造方案

## 一、现状问题

| 问题 | 说明 |
|---|---|
| 数据混杂 | `words` 表同时存词典数据（音标/释义/例句）和用户数据（笔记/标签/收藏） |
| 版权风险 | 导出用户数据时，音标释义例句会一并导出，涉及词典版权 |
| 词库无法更新 | `words` 表里存的是导入时的快照，后续 `dict` 表更新（5万→10万）无法同步 |
| 笔记不共享 | 同一个单词在不同单词本里有多条 `words` 记录，笔记互相隔离 |
| words 表膨胀 | 扩展单词本从 `dict` 复制单词到 `words`，用户数据表越来越庞大 |
| 删除残留 | 删单词本时 `reviews` 复习记录没清理，产生孤儿数据 |

## 二、改造目标

1. **dict 只读**：原始词库不可修改、不可导出、可独立更新
2. **用户数据全局共享**：笔记/收藏/标签按 `term` 跨单词本共享
3. **扩展单词本不污染用户表**：直接引用 `dict`，不再复制到 `words`
4. **导出安全**：只导出用户数据，不带词典数据

## 三、新表结构设计

### 保留不变

**`dict` 表**（独立只读数据库 `dictionary.db`）
```sql
id          INTEGER PRIMARY KEY
word        TEXT        -- 单词本身
phonetic    TEXT        -- 英音音标
phonetic_us TEXT        -- 美音音标
definition  TEXT        -- 英文释义
translation TEXT        -- 中文释义
example     TEXT        -- 例句
frequency   INTEGER     -- 词频排序（越小越常见）
cefr_level  TEXT        -- CEFR等级（a1/a2/b1/b2/c1/c2）
create_time TEXT
update_time TEXT
```

**`decks` 表**（用户数据数据库，基本不变）
```
id | name | description | color | is_default | is_system | word_count | create_time | update_time
```

**`reviews` 表**（不变）
```
id | word_id | interval | repetitions | ease_factor | next_review_time | last_review_time | status | create_time | update_time
```

### 新增表

**`user_word_meta` 表** — 用户全局单词数据（按 term 共享）
```sql
id                  INTEGER PRIMARY KEY AUTOINCREMENT  -- 自增ID
term                TEXT NOT NULL UNIQUE                 -- 单词本身（唯一键）
note                TEXT                                 -- 笔记
tag                 TEXT                                 -- 标签
is_starred          INTEGER DEFAULT 0                    -- 收藏（0/1）
custom_definition   TEXT                                 -- 用户自定义释义（覆盖 dict）
custom_example      TEXT                                 -- 用户自定义例句（覆盖 dict）
custom_phonetic     TEXT                                 -- 用户自定义音标
custom_phonetic_us  TEXT                                 -- 用户自定义美音
difficulty          INTEGER DEFAULT 0                    -- 复习难度（1简单/2中等/3困难），从 words 表移入
status              INTEGER DEFAULT 0                    -- 状态：0=正常，1=待同步，2=已归档（预留）
create_time         TEXT                                 -- 创建时间
update_time         TEXT                                 -- 更新时间
```

### 改造表

**`words` 表** — 瘦身，去掉词典数据字段和用户数据字段

**改造前**：
```sql
id | deck_id | term | phonetic | phonetic_us | definition | example_sentence
| source | is_starred | note | tag | difficulty | word_difficulty | create_time | update_time
```

**改造后**：
```sql
id              INTEGER PRIMARY KEY
deck_id         INTEGER     -- 所属单词本
term            TEXT        -- 单词
phonetic        TEXT        -- 英音音标（保留，高频查询）
phonetic_us     TEXT        -- 美音音标（保留，高频查询）
definition      TEXT        -- 释义（保留，高频查询）
source          INTEGER     -- 0=手动输入, 1=dict导入
word_difficulty INTEGER     -- CEFR等级（1=A1 ~ 6=C2），客观等级，随 dict 导入
deleted_at      TEXT        -- 假删除标记（NULL=正常，有值=已删除时间）
create_time     TEXT
update_time     TEXT
```

**去掉的字段及去向**：

| 去掉的字段 | 去向 | 说明 |
|---|---|---|
| `example_sentence` | ❌ 去掉 | 长文本，实时查 `dict.example` |
| `note` | → `user_word_meta.note` | 用户笔记，全局共享 |
| `tag` | → `user_word_meta.tag` | 用户标签，全局共享 |
| `is_starred` | → `user_word_meta.is_starred` | 收藏状态，全局共享 |
| `difficulty` | → `user_word_meta.difficulty` | 用户主观复习难度（简单/中等/困难），全局共享 |

**保留的字段**：

| 保留的字段 | 说明 |
|---|---|
| `phonetic` / `phonetic_us` | 音标，高频展示，保留 |
| `definition` | 释义，高频展示，保留 |
| `word_difficulty` | CEFR 客观等级（1-6），从 dict 导入时带过来 |
| `source` | 来源标记（0=手动，1=dict） |

**语义变化**：`words` 表从"存单词完整数据"变成"单词本-单词关联 + 核心展示字段"，保留 `id` 给 `reviews` 当外键。

## 四、数据查询逻辑

显示一个单词时，按以下优先级拼装数据：

```
1. 从 words 表获取关联记录（含音标、释义）
2. 从 dict 表获取例句—— 只读
3. 从 user_word_meta 获取用户覆盖数据
   - custom_definition 有值？用用户的 : 用 words 的
   - custom_example 有值？用用户的 : 用 dict 的
   - custom_phonetic 有值？用用户的 : 用 words 的
4. 从 user_word_meta 获取用户专属数据（note / tag / is_starred）
5. 从 reviews 获取复习状态（通过 words.id）
```

## 五、核心场景变更

### 1. 查词/添加单词到单词本
- **当前**：从 dict 查 → 复制音标释义例句插入 words 表
- **改造后**：从 dict 查 → 复制音标释义到 words 表（不复制例句），同时建立关联

### 2. 扩展单词本学习
- **当前**：从 dict 取词 → createWord 插入 words 表（含完整释义例句） → 创建 review
- **改造后**：从 dict 取词 → 复制音标释义到 words 表 → 创建 review
- 扩展单词本不再产生例句副本

### 3. 用户写笔记
- **当前**：更新 words.note
- **改造后**：更新/插入 user_word_meta.note
- 同一个 term 在任何单词本里都可见

### 4. 收藏单词
- **当前**：更新 words.is_starred，同时复制一条记录到收藏单词本
- **改造后**：更新 user_word_meta.is_starred，收藏单词本动态查询所有 is_starred=1 的 term

### 5. 删除单词本
- **当前**：删 decks + 删 words（漏删 reviews）
- **改造后**：
  - 删单词本里的单词：`UPDATE words SET deleted_at = '2026-08-09' WHERE id = ?`（假删除）
  - 关联 reviews 同步标记删除或保留（待确认）
  - user_word_meta 不受影响（全局数据，跟着 term 走）
  - 物理删除在回收站过期后执行

### 6. 导出用户数据
- 导出 decks + words（音标释义，`deleted_at IS NULL`） + user_word_meta + reviews
- 不导出 dict
- 已删除的单词（`deleted_at IS NOT NULL`）不导出
- 导入新设备时，用 term 匹配本地 dict 表显示音标释义

## 六、数据迁移方案

数据库从 v12 升级到 v13：

```sql
-- 1. 新建 user_word_meta 表
CREATE TABLE user_word_meta (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  term TEXT NOT NULL UNIQUE,
  note TEXT,
  tag TEXT,
  is_starred INTEGER DEFAULT 0,
  custom_definition TEXT,
  custom_example TEXT,
  custom_phonetic TEXT,
  custom_phonetic_us TEXT,
  difficulty INTEGER DEFAULT 0,
  status INTEGER DEFAULT 0,
  create_time TEXT,
  update_time TEXT
);

-- 2. words 表数据 → user_word_meta（按 term 去重，取有值的字段）
INSERT OR IGNORE INTO user_word_meta (
  term, note, tag, is_starred, difficulty,
  custom_definition, custom_example, custom_phonetic, custom_phonetic_us,
  status, create_time, update_time
)
SELECT
  term,
  MAX(note) as note,
  MAX(tag) as tag,
  MAX(is_starred) as is_starred,
  MAX(difficulty) as difficulty,
  MAX(definition) as custom_definition,
  MAX(example_sentence) as custom_example,
  MAX(phonetic) as custom_phonetic,
  MAX(phonetic_us) as custom_phonetic_us,
  0 as status,
  datetime('now') as create_time,
  datetime('now') as update_time
FROM words
GROUP BY term;

-- 3. words 表瘦身：删除词典数据字段
-- SQLite 不支持直接删列，需要重建表
-- a. 重命名旧表
ALTER TABLE words RENAME TO words_old;

-- b. 建新表（瘦身版）
CREATE TABLE words (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  deck_id INTEGER NOT NULL,
  term TEXT NOT NULL,
  phonetic TEXT,
  phonetic_us TEXT,
  definition TEXT,
  source INTEGER DEFAULT 0,
  word_difficulty INTEGER DEFAULT 2,
  deleted_at TEXT,
  create_time TEXT,
  update_time TEXT,
  FOREIGN KEY (deck_id) REFERENCES decks(id)
);

-- c. 数据迁回
INSERT INTO words (id, deck_id, term, phonetic, phonetic_us, definition, source, word_difficulty, deleted_at, create_time, update_time)
SELECT id, deck_id, term, phonetic, phonetic_us, definition, source, word_difficulty, NULL as deleted_at, create_time, update_time
FROM words_old;

-- d. 删旧表
DROP TABLE words_old;
```

## 七、代码改动范围

| 模块 | 改动内容 |
|---|---|
| `app_database.dart` | v13 升级脚本：建 user_word_meta 表 + words 表重建 |
| `word_repository.dart` | 读写逻辑：words 表只读写轻量字段，用户数据改查 user_word_meta |
| `deck_repository.dart` | 删除逻辑：假删除（UPDATE deleted_at）+ 回收站机制 |
| `flashcard_widget.dart` | 显示逻辑：dict + user_word_meta 合并 |
| `word_detail_screen.dart` | 同上 |
| `dictionary_search_screen.dart` | 添加单词：words 只插 deck_id + term + source |
| `study_setup_screen.dart` | 扩展单词本准备：words 只插轻量关联 |
| `deck_detail_screen.dart` | 单词列表查询：words JOIN dict JOIN user_word_meta，过滤 `deleted_at IS NULL` |
| `word_edit_screen.dart` | 编辑：写 user_word_meta |
| `word_model.dart` | 去掉 exampleSentence，音标释义保留，例句显示时动态组装 |
| `word_repository.dart` | 新增/改造方法：getWordMeta(term), saveWordMeta(...), getWordsByDeckId 返回组装后数据 |

## 八、遗留问题结论

| 问题 | 结论 |
|---|---|
| 1. 收藏单词本 | **双写**：标星时 `user_word_meta.is_starred=1` + 收藏单词本插入 `words` 记录；取消标星时反向操作 |
| 2. 扩展单词本每日增量 | **不清理**：保留历史 `words` + `reviews` 记录，用户学过的词和复习状态不丢失 |
| 3. dict 表版本不匹配 | **静默兼容**：音标释义在 `words` 表保留，dict 缺失只影响例句，例句空着不报错 |
| 4. user_word_meta 清理 | **统一保留**：详见下文「笔记保留策略」 |

## 九、笔记保留策略与会员设计

### 当前策略（v13 实现）

**统一保留**：单词从单词本删除后，`user_word_meta` 里的笔记/标签/复习难度等数据**全部保留**。

- 技术实现简单，无额外逻辑分支
- 用户体验好，误删后可恢复
- 为后续会员功能埋点

### 未来会员分级策略（待实现）

| 功能 | 免费用户 | 会员 |
|---|---|---|
| 删除单词后笔记保留 | 本地保留（当前统一实现） | 云端备份 |
| 回收站查看与恢复 | **7天内可恢复**（或仅展示回收站，恢复需会员） | **30天内一键恢复**（或永久保留回收站） |
| 换设备/重装恢复 | 笔记丢失 | 登录后云端恢复 |
| 误删恢复 | 手动重新添加单词恢复 | 回收站一键恢复 |
| 多设备同步 | 无 | 手机/平板/网页实时同步 |

### 技术实现预留

当前架构已为未来分级做好预留：

**假删除（Hard Delete vs Soft Delete）**

```sql
-- 当前已实现假删除：
-- 1. words 表已有 deleted_at 字段
-- 2. 删除时 UPDATE deleted_at = 当前时间，不物理删除
-- 3. 查询时加 WHERE deleted_at IS NULL
-- 4. 回收站页面查询 deleted_at IS NOT NULL 的记录
```

**云端同步预留**

```
user_word_meta 表数据天然适合同步：
- 按 term 全局，无 deck_id 绑定，同步逻辑简单
- 数据量小（用户写了笔记的词才有一条记录）
- 冲突处理简单：以最新 update_time 为准
```

### UI 埋点（当前可预留）

在「设置」或「我的」页面预留入口：

> **已删除单词的笔记（3 条）**
> 
> 被删除的单词笔记仍保留在本地，重新添加单词可自动恢复。
> 
> [升级会员] 开启云端备份，换设备不丢失。

此入口当前点击可展示被删单词列表，未来有云后增加「云端备份」按钮。
