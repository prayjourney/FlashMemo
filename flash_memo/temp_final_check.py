import sqlite3

db = sqlite3.connect('assets/dictionary.db')
c = db.cursor()

# 最终统计
c.execute("SELECT COUNT(*) FROM dict WHERE word LIKE '% %' AND example IS NOT NULL AND example != ''")
total = c.fetchone()[0]
c.execute("SELECT COUNT(*) FROM dict WHERE word LIKE '% %'")
all_phrases = c.fetchone()[0]
print(f'词组有例句: {total} / {all_phrases} ({total/all_phrases*100:.1f}%)')

# 按级别
c.execute("""
SELECT cefr_level, COUNT(*) as total,
       SUM(CASE WHEN example IS NOT NULL AND example != '' THEN 1 ELSE 0 END) as with_ex
FROM dict WHERE word LIKE '% %'
GROUP BY cefr_level
""")
print('\n按级别:')
for row in c.fetchall():
    print(f'  {row[0]}: {row[2]} / {row[1]} ({row[2]/row[1]*100:.1f}%)')

# 抽样中英对照例句
c.execute("SELECT word, example FROM dict WHERE word LIKE '% %' AND example IS NOT NULL AND example != '' ORDER BY RANDOM() LIMIT 5")
print('\n抽样例句:')
for row in c.fetchall():
    print(f'  {row[0]}:')
    for line in row[1].split('\n'):
        print(f'    {line}')

db.close()
