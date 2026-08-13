import sqlite3

db = sqlite3.connect('assets/dictionary.db')
c = db.cursor()

for level in ['a2', 'b1', 'b2', 'c1']:
    c.execute("SELECT COUNT(*) FROM dict WHERE word LIKE '% %' AND cefr_level = ?", (level,))
    total = c.fetchone()[0]
    c.execute("SELECT COUNT(*) FROM dict WHERE word LIKE '% %' AND cefr_level = ? AND example IS NOT NULL AND example != ''", (level,))
    with_ex = c.fetchone()[0]
    print(f'{level}: {with_ex} / {total} ({with_ex/total*100:.1f}%)')

# 抽样 a2 有例句的
c.execute("SELECT word FROM dict WHERE word LIKE '% %' AND cefr_level = 'a2' AND example IS NOT NULL AND example != '' ORDER BY RANDOM() LIMIT 20")
print('\n=== a2 有例句的词组 ===')
for row in c.fetchall():
    print(f'  {row[0]}')

# 抽样 a2 无例句的
c.execute("SELECT word FROM dict WHERE word LIKE '% %' AND cefr_level = 'a2' AND (example IS NULL OR example = '') ORDER BY RANDOM() LIMIT 20")
print('\n=== a2 无例句的词组 ===')
for row in c.fetchall():
    print(f'  {row[0]}')

db.close()
