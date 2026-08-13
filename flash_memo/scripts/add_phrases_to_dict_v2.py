import csv
import sqlite3
import re
from datetime import datetime
from statistics import median

ECDICT_CSV = 'temp/ecdict.csv'
DB_PATH = 'assets/dictionary.db'
PHRASE_TARGET = 8000

# 手动整理的核心常用词组（确保这些必被包含）
CORE_PHRASES = [
    # Phrasal verbs
    'give up', 'take off', 'turn on', 'turn off', 'look after', 'look for',
    'look forward to', 'get up', 'get on', 'get off', 'put on', 'put off',
    'take care of', 'come back', 'go away', 'sit down', 'stand up',
    'wake up', 'grow up', 'pick up', 'set up', 'break down', 'catch up',
    'check in', 'check out', 'clean up', 'come across', 'come up with',
    'cut down', 'deal with', 'die out', 'do away with', 'dress up',
    'drop off', 'eat out', 'fall behind', 'fall out', 'figure out',
    'fill in', 'fill out', 'find out', 'get along', 'get away',
    'get back', 'get by', 'get in', 'get into', 'get out',
    'get over', 'get rid of', 'get through', 'give away', 'give back',
    'give in', 'give out', 'go ahead', 'go back', 'go by',
    'go down', 'go off', 'go on', 'go out', 'go over',
    'go through', 'hand in', 'hand out', 'hang on', 'hang up',
    'head for', 'hold on', 'hurry up', 'join in', 'keep on',
    'keep up', 'kick out', 'lay off', 'leave out', 'let down',
    'lie down', 'live on', 'log in', 'log on', 'look into',
    'look out', 'look over', 'look up', 'make out', 'make up',
    'mix up', 'move in', 'move out', 'pay back', 'pay off',
    'point out', 'pull over', 'put away', 'put back', 'put down',
    'put out', 'put up', 'put up with', 'reach out',
    'ring up', 'rule out', 'run away', 'run into', 'run out',
    'run out of', 'send back', 'send out', 'set off', 'set out',
    'show off', 'show up', 'shut down', 'shut up', 'slow down',
    'sort out', 'speak up', 'split up', 'stand for', 'stand out',
    'stay up', 'step up', 'switch off', 'switch on', 'take away',
    'take back', 'take down', 'take in', 'take on', 'take out',
    'take over', 'take up', 'talk over', 'tear down', 'tell off',
    'think over', 'throw away', 'try on', 'try out', 'turn around',
    'turn away', 'turn back', 'turn down', 'turn into', 'turn out',
    'turn over', 'turn up', 'use up', 'wait for', 'walk away',
    'walk out', 'warm up', 'wash up', 'watch out', 'wear out',
    'work out', 'write down', 'write out',
    # 介词词组
    'according to', 'because of', 'instead of', 'apart from',
    'in spite of', 'due to', 'out of', 'up to', 'away from',
    'back to', 'close to', 'next to', 'prior to', 'thanks to',
    # 常见搭配
    'make sure', 'make sense', 'make money', 'make friends', 'make progress',
    'take place', 'take part', 'take action', 'take advantage',
    'pay attention', 'have fun', 'have trouble', 'have difficulty',
    'do homework', 'do business', 'catch cold', 'lose weight',
    'save money', 'save time', 'spend time', 'waste time',
    'meet need', 'face problem',
]

# 加载当前词库
conn = sqlite3.connect(DB_PATH)
cursor = conn.cursor()
cursor.execute("SELECT word, frequency FROM dict")
word_freq = {row[0].lower(): row[1] or 999999 for row in cursor.fetchall()}
conn.close()

english_only_pattern = re.compile(r'^[a-zA-Z\s]+$')
skip_prefixes = ('a ', 'an ', 'the ')
professional_tags = re.compile(r'\[(计|法|经|医|化|机|电|网络|水文|地质|水产|船|农|林|昆|商|建|船)]')

# 排除以这些语法词开头的词组（它们通常不是独立常用词条）
grammar_starters = {
    'be', 'to', 'of', 'and', 'it', 'that', 'this', 'have', 'do', 'not',
    'or', 'but', 'if', 'so', 'all', 'any', 'no', 'what', 'who', 'which',
    'there', 'here', 'them', 'they', 'we', 'you', 'he', 'she', 'his',
    'her', 'my', 'your', 'our', 'their', 'am', 'is', 'are', 'was', 'were',
    'been', 'has', 'had', 'did', 'done', 'does', 'can', 'could', 'will',
    'would', 'shall', 'should', 'may', 'might', 'must', 'ought',
}

def get_phrase_score(parts):
    """用 median frequency 排序，避免极端值影响"""
    freqs = sorted([word_freq.get(p, 999999) for p in parts])
    return median(freqs)

# 从 ECDICT 中加载所有词组
ecdict_phrases = {}
with open(ECDICT_CSV, 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        word = row.get('word', '').strip()
        if ' ' not in word:
            continue
        translation = row.get('translation', '').strip()
        if not translation:
            continue
        if not english_only_pattern.match(word):
            continue
        ecdict_phrases[word.lower()] = {
            'word': word,
            'phonetic': row.get('phonetic', '').strip(),
            'definition': row.get('definition', '').strip(),
            'translation': translation,
            'oxford': row.get('oxford', '').strip(),
            'collins': row.get('collins', '').strip(),
            'tag': row.get('tag', '').strip(),
        }

# 先收集核心词组
core_found = []
core_missing = []
for phrase in CORE_PHRASES:
    if phrase.lower() in ecdict_phrases:
        info = ecdict_phrases[phrase.lower()]
        parts = phrase.lower().split()
        core_found.append({
            'word': info['word'],
            'phonetic': info['phonetic'],
            'definition': info['definition'],
            'translation': info['translation'],
            'oxford': info['oxford'],
            'collins': info['collins'],
            'tag': info['tag'],
            'score': get_phrase_score(parts),
            'is_core': True,
        })
    else:
        core_missing.append(phrase)

print(f'核心词组: 找到 {len(core_found)}, 缺失 {len(core_missing)}')
if core_missing:
    print(f'  缺失: {core_missing}')

# 自动筛选其他词组
auto_phrases = []
for word_lower, info in ecdict_phrases.items():
    word = info['word']
    translation = info['translation']

    # 已在核心列表中，跳过
    if word_lower in [p.lower() for p in CORE_PHRASES]:
        continue

    # 过滤条件
    if word.startswith(skip_prefixes):
        continue
    if word[0].isupper():
        continue

    parts = word_lower.split()
    if len(parts) not in (2, 3):
        continue
    if not all(p in word_freq for p in parts):
        continue
    if any(len(p) == 1 for p in parts):
        continue
    if 'the' in parts:
        continue
    if professional_tags.search(translation):
        continue
    if parts[0] in grammar_starters:
        continue

    score = get_phrase_score(parts)
    auto_phrases.append({
        'word': word,
        'phonetic': info['phonetic'],
        'definition': info['definition'],
        'translation': translation,
        'oxford': info['oxford'],
        'collins': info['collins'],
        'tag': info['tag'],
        'score': score,
        'is_core': False,
    })

print(f'自动筛选词组: {len(auto_phrases)}')

# 排序并选取
auto_phrases.sort(key=lambda x: x['score'])
remaining_slots = PHRASE_TARGET - len(core_found)
selected_auto = auto_phrases[:remaining_slots] if remaining_slots > 0 else []

selected = core_found + selected_auto

print(f'最终选取: {len(selected)} (核心 {len(core_found)} + 自动 {len(selected_auto)})')

# 显示样本
print()
print('=== 核心词组样本 ===')
for p in core_found[:15]:
    print(f"  {p['word']} -> {p['translation'][:50]}")

print()
print('=== 自动词组样本（最常用）===')
for p in selected_auto[:15]:
    print(f"  {p['word']} (score={p['score']:.0f}) -> {p['translation'][:50]}")

print()
print('=== 自动词组样本（边界）===')
for p in selected_auto[-10:]:
    print(f"  {p['word']} (score={p['score']:.0f}) -> {p['translation'][:50]}")

# 追加到数据库
conn = sqlite3.connect(DB_PATH)
cursor = conn.cursor()

now = datetime.now().isoformat()
inserted = 0
skipped_dup = 0

for p in selected:
    cursor.execute("SELECT id FROM dict WHERE word = ?", (p['word'],))
    if cursor.fetchone():
        skipped_dup += 1
        continue

    cefr = 'c1'
    if p['oxford'] == '1':
        cefr = 'b1'

    cursor.execute('''
        INSERT INTO dict (word, phonetic, definition, translation, example, frequency,
                          cefr_level, tags, collins, oxford, create_time, update_time)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''', (
        p['word'],
        p['phonetic'],
        p['definition'],
        p['translation'],
        '',
        int(p['score']),
        cefr,
        p['tag'],
        p['collins'],
        p['oxford'],
        now,
        now,
    ))
    inserted += 1

conn.commit()

cursor.execute("SELECT COUNT(*) FROM dict WHERE word LIKE '% %'")
phrase_count = cursor.fetchone()[0]
cursor.execute("SELECT COUNT(*) FROM dict")
total_count = cursor.fetchone()[0]

conn.close()

print()
print('=== 导入完成 ===')
print(f'成功插入: {inserted}')
print(f'跳过重复: {skipped_dup}')
print(f'词库总词条: {total_count}')
print(f'词组数量: {phrase_count}')
