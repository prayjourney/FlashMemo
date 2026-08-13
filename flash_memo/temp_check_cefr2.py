import sqlite3, csv
from collections import Counter

# 1. 查看数据库中词组的 collins 和 oxford 分布
db = sqlite3.connect('assets/dictionary.db')
c = db.cursor()

c.execute("SELECT collins, COUNT(*) FROM dict WHERE word LIKE '% %' GROUP BY collins")
print('=== 词组 collins 分布 ===')
for row in c.fetchall():
    print(f'  {row[0] or "NULL"}: {row[1]}')

c.execute("SELECT oxford, COUNT(*) FROM dict WHERE word LIKE '% %' GROUP BY oxford")
print('\n=== 词组 oxford 分布 ===')
for row in c.fetchall():
    print(f'  {row[0] or "NULL"}: {row[1]}')

# 2. 看看 ECDICT 中词组的 collins/oxford 分布
ecdict_collins = Counter()
ecdict_oxford = Counter()
with open('temp_ecdict/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        if ' ' in row['word']:
            if row.get('collins'):
                ecdict_collins[row['collins']] += 1
            if row.get('oxford'):
                ecdict_oxford[row['oxford']] += 1

print('\n=== ECDICT 词组 collins 分布 ===')
for k, v in sorted(ecdict_collins.items(), key=lambda x: -x[1]):
    print(f'  {k}: {v}')

print('\n=== ECDICT 词组 oxford 分布 ===')
for k, v in sorted(ecdict_oxford.items(), key=lambda x: -x[1]):
    print(f'  {k}: {v}')

# 3. 抽样看看一些常见词组的 collins/oxford
c.execute("SELECT word, cefr_level, collins, oxford FROM dict WHERE word LIKE '% %' AND cefr_level = 'c1' LIMIT 20")
print('\n=== 抽样 c1 词组 ===')
for row in c.fetchall():
    print(f'  {row[0]}: cefr={row[1]}, collins={row[2]}, oxford={row[3]}')

db.close()
