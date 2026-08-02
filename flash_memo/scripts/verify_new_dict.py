import sqlite3
import json

DB_PATH = 'assets/dictionary.db'
JSON_PATH = 'assets/data/default_words.json'

conn = sqlite3.connect(DB_PATH)
cursor = conn.cursor()

# 1. 检查表结构
print('=== Table Structure ===')
cursor.execute('PRAGMA table_info(dict)')
for r in cursor.fetchall():
    print(f'  {r}')

# 2. 统计
cursor.execute('SELECT COUNT(*) FROM dict')
total = cursor.fetchone()[0]
print(f'\n=== Total: {total} ===')

# 3. CEFR 分布
cursor.execute('SELECT cefr_level, COUNT(*) FROM dict GROUP BY cefr_level ORDER BY cefr_level')
print('\n=== CEFR Distribution ===')
for row in cursor.fetchall():
    print(f'  {row[0]}: {row[1]}')

# 4. Oxford 3000 标记分布
cursor.execute("SELECT oxford, COUNT(*) FROM dict GROUP BY oxford ORDER BY oxford")
print('\n=== Oxford 3000 Distribution ===')
for row in cursor.fetchall():
    print(f'  oxford={row[0]}: {row[1]}')

# 5. 检查 default_words.json 中的词是否都在 dictionary.db 中
with open(JSON_PATH, 'r', encoding='utf-8') as f:
    default_words = json.load(f)

missing = []
mismatched_cefr = []
for w in default_words:
    term = w['term'].lower()
    expected_cefr = w.get('cefr_level', '')
    cursor.execute('SELECT cefr_level, oxford FROM dict WHERE LOWER(word) = ?', (term,))
    row = cursor.fetchone()
    if not row:
        missing.append(term)
    elif expected_cefr and row[0] != expected_cefr:
        mismatched_cefr.append((term, expected_cefr, row[0]))

print(f'\n=== Default Words Coverage ===')
print(f'  Total in default_words.json: {len(default_words)}')
print(f'  Missing in dictionary.db: {len(missing)}')
if missing:
    print(f'  Missing words: {missing[:20]}')
print(f'  CEFR mismatched: {len(mismatched_cefr)}')
if mismatched_cefr:
    for term, expected, actual in mismatched_cefr[:10]:
        print(f'    {term}: expected={expected}, actual={actual}')

# 6. 样本检查
print('\n=== Sample Entries (various CEFR) ===')
for level in ['a1', 'a2', 'b1', 'b2', 'c1']:
    cursor.execute('SELECT word, phonetic, translation, frequency, cefr_level, oxford FROM dict WHERE cefr_level = ? LIMIT 3', (level,))
    rows = cursor.fetchall()
    print(f'\n  {level}:')
    for row in rows:
        print(f'    {row}')

# 7. 音标覆盖率
cursor.execute("SELECT COUNT(*) FROM dict WHERE phonetic IS NOT NULL AND phonetic != ''")
has_phonetic = cursor.fetchone()[0]
cursor.execute("SELECT COUNT(*) FROM dict WHERE phonetic IS NULL OR phonetic = ''")
no_phonetic = cursor.fetchone()[0]
print(f'\n=== Phonetic Coverage ===')
print(f'  Has phonetic: {has_phonetic}')
print(f'  No phonetic: {no_phonetic}')

# 8. 检查高频无音标词
cursor.execute("SELECT word, frequency FROM dict WHERE phonetic IS NULL OR phonetic = '' ORDER BY frequency LIMIT 10")
print(f'\n=== High-freq words without phonetic ===')
for row in cursor.fetchall():
    print(f'  {row}')

conn.close()
