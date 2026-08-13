import sqlite3
from collections import Counter

db = sqlite3.connect('assets/dictionary.db')
c = db.cursor()

# 词组 cefr_level 分布
c.execute("SELECT cefr_level, COUNT(*) FROM dict WHERE word LIKE '% %' GROUP BY cefr_level")
print('=== 词组 cefr_level 分布 ===')
for row in c.fetchall():
    print(f'  {row[0] or "NULL"}: {row[1]}')

# 单词 cefr_level 分布
c.execute("SELECT cefr_level, COUNT(*) FROM dict WHERE word NOT LIKE '% %' GROUP BY cefr_level")
print('\n=== 单词 cefr_level 分布 ===')
for row in c.fetchall():
    print(f'  {row[0] or "NULL"}: {row[1]}')

# 看看有哪些非 c1 的词组
c.execute("SELECT word, cefr_level FROM dict WHERE word LIKE '% %' AND cefr_level != 'c1' AND cefr_level IS NOT NULL")
rows = c.fetchall()
print(f'\n=== 非 c1 词组: {len(rows)} 个 ===')
for w, lv in rows[:30]:
    print(f'  {w}: {lv}')

# 看看 ECDICT 中词组的 tag 分布
import csv
tags = Counter()
with open('temp_ecdict/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        if ' ' in row['word']:
            tag = row.get('tag', '')
            if tag:
                tags[tag] += 1

print('\n=== ECDICT 词组 tag 分布 (top 20) ===')
for tag, count in tags.most_common(20):
    print(f'  {tag}: {count}')

db.close()
