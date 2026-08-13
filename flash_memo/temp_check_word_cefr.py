import sqlite3
from collections import Counter

db = sqlite3.connect('assets/dictionary.db')
c = db.cursor()

# 建立单词到 cefr_level 的映射
c.execute("SELECT word, cefr_level FROM dict WHERE word NOT LIKE '% %'")
word_cefr = {row[0].lower(): row[1] for row in c.fetchall()}

# 给 cefr 赋数值
cefr_score = {'a1': 1, 'a2': 2, 'b1': 3, 'b2': 4, 'c1': 5, None: 0, '': 0}
score_name = {0: 'NULL', 1: 'a1', 2: 'a2', 3: 'b1', 4: 'b2', 5: 'c1'}

# 统计无 collins 的词组，按组成单词最高 cefr 分布
c.execute("SELECT word FROM dict WHERE word LIKE '% %' AND (collins IS NULL OR collins = '')")
rows = c.fetchall()

max_scores = Counter()
min_scores = Counter()
for row in rows:
    word = row[0]
    parts = word.lower().replace("'", '').split()
    scores = [cefr_score.get(word_cefr.get(p, None), 0) for p in parts if p not in ('to', 'of', 'in', 'on', 'at', 'for', 'with', 'by', 'from', 'up', 'out', 'off', 'down', 'over', 'away', 'back', 'into', 'about', 'as', 'into')]
    # 如果没有实词，就取所有词
    if not scores:
        scores = [cefr_score.get(word_cefr.get(p, None), 0) for p in parts]
    max_s = max(scores) if scores else 0
    min_s = min(scores) if scores else 0
    max_scores[max_s] += 1
    min_scores[min_s] += 1

print('=== 无 collins 词组：组成单词最高 cefr 分布 ===')
for s in sorted(max_scores.keys()):
    print(f'  {score_name[s]}: {max_scores[s]}')

print('\n=== 无 collins 词组：组成单词最低 cefr 分布 ===')
for s in sorted(min_scores.keys()):
    print(f'  {score_name[s]}: {min_scores[s]}')

# 抽样看看
print('\n=== 抽样：最高 cefr=a1 的词组 ===')
c.execute("SELECT word FROM dict WHERE word LIKE '% %' AND (collins IS NULL OR collins = '')")
count = 0
for row in c.fetchall():
    word = row[0]
    parts = word.lower().replace("'", '').split()
    scores = [cefr_score.get(word_cefr.get(p, None), 0) for p in parts]
    if max(scores) == 1:
        print(f'  {word}')
        count += 1
        if count >= 20:
            break

print('\n=== 抽样：最高 cefr=a2 的词组 ===')
c.execute("SELECT word FROM dict WHERE word LIKE '% %' AND (collins IS NULL OR collins = '')")
count = 0
for row in c.fetchall():
    word = row[0]
    parts = word.lower().replace("'", '').split()
    scores = [cefr_score.get(word_cefr.get(p, None), 0) for p in parts]
    if max(scores) == 2:
        print(f'  {word}')
        count += 1
        if count >= 20:
            break

db.close()
