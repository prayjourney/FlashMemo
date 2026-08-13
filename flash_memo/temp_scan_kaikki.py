import sqlite3, re, time

DB_PATH = 'assets/dictionary.db'
KAIKKI_PATH = r'C:\Users\zgy-io\Desktop\2\kaikki.org-dictionary-English.jsonl'

# 读取没有例句的词组
db = sqlite3.connect(DB_PATH)
c = db.cursor()
c.execute("SELECT word FROM dict WHERE word LIKE '% %' AND (example IS NULL OR example = '')")
missing_phrases = {row[0] for row in c.fetchall()}
print(f'Missing phrases: {len(missing_phrases)}')
db.close()

# 快速扫描 kaikki，统计匹配的词组
word_pattern = re.compile(r'"word":"([^"]+)"')
matched = set()
total = 0
start = time.time()

with open(KAIKKI_PATH, 'r', encoding='utf-8') as f:
    for line in f:
        total += 1
        m = word_pattern.search(line[:200])  # 只搜前200字符
        if m:
            word = m.group(1)
            if word in missing_phrases:
                matched.add(word)

        if total % 500000 == 0:
            print(f'  {total:,} lines, {len(matched)} matched, {time.time()-start:.0f}s')

print(f'\nDone: {total:,} lines')
print(f'Matched phrases in kaikki: {len(matched)} / {len(missing_phrases)}')

# 抽样看看
import random
sample = random.sample(list(matched), min(20, len(matched)))
print('\nSample matched phrases:')
for w in sample:
    print(f'  {w}')
