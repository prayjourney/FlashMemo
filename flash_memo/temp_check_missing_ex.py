import sqlite3

db = sqlite3.connect('assets/dictionary.db')
c = db.cursor()

# 没有例句的词组抽样
c.execute("SELECT word, cefr_level FROM dict WHERE word LIKE '% %' AND (example IS NULL OR example = '') ORDER BY RANDOM() LIMIT 30")
print('=== 无例句词组抽样 ===')
for row in c.fetchall():
    print(f'  {row[0]} ({row[1]})')

# 按级别统计无例句
c.execute("SELECT cefr_level, COUNT(*) FROM dict WHERE word LIKE '% %' AND (example IS NULL OR example = '') GROUP BY cefr_level")
print('\n=== 无例句词组按级别分布 ===')
for row in c.fetchall():
    print(f'  {row[0]}: {row[1]}')

# 有例句的抽样
c.execute("SELECT word, example FROM dict WHERE word LIKE '% %' AND example IS NOT NULL AND example != '' ORDER BY RANDOM() LIMIT 5")
print('\n=== 有例句词组抽样 ===')
for row in c.fetchall():
    print(f'  {row[0]}: {row[1][:80]}...')

db.close()
