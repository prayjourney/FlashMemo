import sqlite3, csv, os

DB_PATH = 'assets/dictionary.db'
ECDICT_CSV = 'temp_ecdict/ecdict.csv'

# 1. 数据库中词组例句现状
db = sqlite3.connect(DB_PATH)
c = db.cursor()
c.execute("SELECT COUNT(*) FROM dict WHERE word LIKE '% %' AND example IS NOT NULL AND example != ''")
with_example = c.fetchone()[0]
c.execute("SELECT COUNT(*) FROM dict WHERE word LIKE '% %'")
total = c.fetchone()[0]
print(f'数据库词组有例句: {with_example} / {total}')

# 2. ECDICT 中词组有多少带例句
ecdict_examples = 0
ecdict_words_with_ex = []
with open(ECDICT_CSV, 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        if ' ' in row['word']:
            ex = row.get('example', '').strip()
            if ex and ex != 'NULL':
                ecdict_examples += 1
                if len(ecdict_words_with_ex) < 10:
                    ecdict_words_with_ex.append((row['word'], ex[:80]))
print(f'\nECDICT 词组有例句: {ecdict_examples}')
for w, ex in ecdict_words_with_ex:
    print(f'  {w}: {ex}...')

# 3. Tatoeba 数据文件检查
tatoeba_files = ['temp/sentences.csv', 'temp/links.csv', 'temp/sentences.csv.bz2', 'temp/links.csv.bz2']
print('\n=== Tatoeba 文件检查 ===')
for f in tatoeba_files:
    if os.path.exists(f):
        size = os.path.getsize(f)
        print(f'  {f}: {size/1024/1024:.1f} MB')
    else:
        print(f'  {f}: 不存在')

# 4. 抽样看看数据库中已有的例句格式
c.execute("SELECT word, example FROM dict WHERE example IS NOT NULL AND example != '' LIMIT 5")
print('\n=== 数据库中已有例句抽样 ===')
for row in c.fetchall():
    print(f'  {row[0]}: {row[1][:100]}...')

db.close()
