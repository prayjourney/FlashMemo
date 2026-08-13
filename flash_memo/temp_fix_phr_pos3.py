import sqlite3, csv, re

DB_PATH = 'assets/dictionary.db'
ECDICT_CSV = 'temp_ecdict/ecdict.csv'

# 1. 从ECDICT提取所有标记为动词的单词（直接匹配vi./vt./v.）
verbs_from_ecdict = set()
with open(ECDICT_CSV, 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        word = row['word'].strip().lower()
        if ' ' in word or '-' in word or "'" in word:
            continue
        trans = row.get('translation', '')
        # 直接匹配vi./vt./v.，不限制前缀
        if re.search(r'vi\.|vt\.|v\.', trans):
            verbs_from_ecdict.add(word)

print(f'Verbs from ECDICT: {len(verbs_from_ecdict)}')
for w in ['clean', 'deal', 'dress', 'figure', 'find', 'log', 'rule', 'slow']:
    print(f'  {w}: {w in verbs_from_ecdict}')

# 2. 修正数据库中 phr. 的词组
db = sqlite3.connect(DB_PATH)
c = db.cursor()

c.execute("SELECT id, word, translation FROM dict WHERE word LIKE '% %' AND translation LIKE 'phr. %'")
rows = c.fetchall()

fixed = 0
still_phr = 0
preview_fix = []
preview_remain = []

for row_id, word, translation in rows:
    first = word.lower().split()[0]
    if first in verbs_from_ecdict:
        new_trans = 'v. ' + translation[5:]  # 去掉 'phr. ' 换成 'v. '
        c.execute("UPDATE dict SET translation = ? WHERE id = ?", (new_trans, row_id))
        fixed += 1
        if len(preview_fix) < 10:
            preview_fix.append(word)
    else:
        still_phr += 1
        if len(preview_remain) < 10:
            preview_remain.append(word)

db.commit()

print(f'Fixed to v.: {fixed}')
print(f'Still phr.: {still_phr}')
print(f'Preview fixed: {preview_fix}')
print(f'Preview remain: {preview_remain}')

# 3. 最终统计
for prefix in ['v.', 'adv.', 'prep.', 'adj.', 'phr.', 'n.', 'vt.', 'vi.']:
    c.execute(f"SELECT COUNT(*) FROM dict WHERE word LIKE '% %' AND translation LIKE '{prefix} %'")
    count = c.fetchone()[0]
    print(f'{prefix:6s}: {count}')

db.close()
