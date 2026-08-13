import csv
import sqlite3
import re
from datetime import datetime

ECDICT_CSV = 'temp/ecdict.csv'
DB_PATH = 'assets/dictionary.db'
PHRASE_TARGET = 8000  # 目标词组数量

# 加载当前词库中的单词频率
conn = sqlite3.connect(DB_PATH)
cursor = conn.cursor()
cursor.execute("SELECT word, frequency FROM dict")
word_freq = {row[0].lower(): row[1] or 999999 for row in cursor.fetchall()}
conn.close()

print(f'当前词库单词数: {len(word_freq)}')

english_only_pattern = re.compile(r'^[a-zA-Z\s]+$')
skip_prefixes = ('a ', 'an ', 'the ', 'A ', 'An ', 'The ')
# 专业领域标记
professional_tags = re.compile(r'\[(计|法|经|医|化|机|电|网络|水文|地质|水产|船|农|林|昆|商|建|船)]')

def get_phrase_score(parts):
    """计算词组分数（组成单词平均频率，越低越常用）"""
    freqs = [word_freq.get(p, 999999) for p in parts]
    if not freqs:
        return 999999
    return sum(freqs) / len(freqs)

phrases = []

with open(ECDICT_CSV, 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        word = row.get('word', '').strip()
        if ' ' not in word:
            continue

        translation = row.get('translation', '').strip()
        if not translation:
            continue

        # 过滤条件
        if not english_only_pattern.match(word):
            continue
        if word.startswith(skip_prefixes):
            continue
        if word[0].isupper():
            continue

        parts = word.lower().split()
        word_count = len(parts)
        if word_count not in (2, 3, 4):
            continue
        if not all(p in word_freq for p in parts):
            continue
        if any(len(p) == 1 for p in parts):
            continue
        if professional_tags.search(translation):
            continue

        score = get_phrase_score(parts)
        phrases.append({
            'word': word,
            'phonetic': row.get('phonetic', '').strip(),
            'definition': row.get('definition', '').strip(),
            'translation': translation,
            'oxford': row.get('oxford', '').strip(),
            'collins': row.get('collins', '').strip(),
            'tag': row.get('tag', '').strip(),
            'score': score,
            'word_count': word_count,
        })

print(f'通过筛选的词组: {len(phrases)}')

# 按分数排序（越常用越靠前），取前 N 个
phrases.sort(key=lambda x: x['score'])
selected = phrases[:PHRASE_TARGET]

print(f'选取词组: {len(selected)}')
print(f'  2词: {sum(1 for p in selected if p["word_count"] == 2)}')
print(f'  3词: {sum(1 for p in selected if p["word_count"] == 3)}')
print(f'  4词: {sum(1 for p in selected if p["word_count"] == 4)}')

# 显示部分样本
print()
print('=== 最常用词组样本 ===')
for p in selected[:20]:
    print(f"  {p['word']} (score={p['score']:.0f}) -> {p['translation'][:50]}")

print()
print('=== 边界词组样本 ===')
for p in selected[-10:]:
    print(f"  {p['word']} (score={p['score']:.0f}) -> {p['translation'][:50]}")

# 追加到数据库
conn = sqlite3.connect(DB_PATH)
cursor = conn.cursor()

now = datetime.now().isoformat()
inserted = 0
skipped_dup = 0

for p in selected:
    # 检查是否已存在
    cursor.execute("SELECT id FROM dict WHERE word = ?", (p['word'],))
    if cursor.fetchone():
        skipped_dup += 1
        continue

    # 推断 CEFR：词组默认 c1，Oxford 收录的降级到 b1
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
        '',  # example 暂空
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

# 验证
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
