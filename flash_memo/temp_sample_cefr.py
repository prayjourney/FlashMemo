import sqlite3
db = sqlite3.connect('assets/dictionary.db')
c = db.cursor()

c.execute("SELECT word FROM dict WHERE word LIKE '% %' AND cefr_level = 'c1' ORDER BY RANDOM() LIMIT 30")
print('=== 抽样 c1 词组 ===')
for row in c.fetchall():
    print(f'  {row[0]}')

c.execute("SELECT word FROM dict WHERE word LIKE '% %' AND cefr_level = 'b2' ORDER BY RANDOM() LIMIT 20")
print('\n=== 抽样 b2 词组 ===')
for row in c.fetchall():
    print(f'  {row[0]}')

db.close()
