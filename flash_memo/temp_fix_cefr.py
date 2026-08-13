import sqlite3, csv, re
from collections import Counter

DB_PATH = 'assets/dictionary.db'
ECDICT_CSV = 'temp_ecdict/ecdict.csv'

# 1. 从 ECDICT 读取词组的 collins 和 oxford 数据
ecdict_data = {}
with open(ECDICT_CSV, 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        word = row['word'].strip().lower()
        if ' ' not in word:
            continue
        collins = row.get('collins', '').strip()
        oxford = row.get('oxford', '').strip()
        tag = row.get('tag', '').strip()
        if collins or oxford or tag:
            ecdict_data[word] = {
                'collins': int(collins) if collins.isdigit() else None,
                'oxford': int(oxford) if oxford.isdigit() else None,
                'tag': tag,
            }

print(f'ECDICT 中有元数据的词组: {len(ecdict_data)}')

# 2. 看看数据库里有多少词组能匹配上
db = sqlite3.connect(DB_PATH)
c = db.cursor()
c.execute("SELECT word FROM dict WHERE word LIKE '% %'")
words_in_db = [row[0].lower() for row in c.fetchall()]
matched = sum(1 for w in words_in_db if w in ecdict_data)
print(f'数据库词组能匹配 ECDICT 的: {matched} / {len(words_in_db)}')

# 3. 更新数据库的 collins 和 oxford 字段（如果当前为空）
updated = 0
for word in words_in_db:
    if word not in ecdict_data:
        continue
    meta = ecdict_data[word]
    # 只更新当前为空的字段
    c.execute("SELECT collins, oxford, tags FROM dict WHERE word = ?", (word,))
    row = c.fetchone()
    if not row:
        continue
    current_collins, current_oxford, current_tags = row
    new_collins = current_collins if current_collins else (str(meta['collins']) if meta['collins'] else None)
    new_oxford = current_oxford if current_oxford else (str(meta['oxford']) if meta['oxford'] else None)
    new_tags = current_tags if current_tags else meta['tag']
    
    if new_collins != current_collins or new_oxford != current_oxford or new_tags != current_tags:
        c.execute(
            "UPDATE dict SET collins = ?, oxford = ?, tags = ? WHERE word = ?",
            (new_collins, new_oxford, new_tags, word)
        )
        updated += 1

db.commit()
print(f'更新了 {updated} 个词组的元数据')

# 4. 更新后再看分布
c.execute("SELECT collins, COUNT(*) FROM dict WHERE word LIKE '% %' AND collins IS NOT NULL AND collins != '' GROUP BY collins")
print('\n=== 更新后词组 collins 分布 ===')
for row in c.fetchall():
    print(f'  {row[0]}: {row[1]}')

c.execute("SELECT oxford, COUNT(*) FROM dict WHERE word LIKE '% %' AND oxford IS NOT NULL AND oxford != '' GROUP BY oxford")
print('\n=== 更新后词组 oxford 分布 ===')
for row in c.fetchall():
    print(f'  {row[0]}: {row[1]}')

# 5. 检查更新后仍为空 collins 的词组数量
c.execute("SELECT COUNT(*) FROM dict WHERE word LIKE '% %' AND (collins IS NULL OR collins = '')")
print(f'\n仍无 collins 的词组: {c.fetchone()[0]}')

db.close()
