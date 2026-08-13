import sqlite3
db = sqlite3.connect('assets/dictionary.db')
c = db.cursor()
# 查找没有词性标记的词组
c.execute("""
    SELECT word, translation FROM dict WHERE word LIKE '% %' 
    AND translation NOT LIKE 'n.%' 
    AND translation NOT LIKE 'v.%' 
    AND translation NOT LIKE 'vt.%' 
    AND translation NOT LIKE 'vi.%' 
    AND translation NOT LIKE 'adj.%' 
    AND translation NOT LIKE 'adv.%' 
    AND translation NOT LIKE 'prep.%'
    AND translation NOT LIKE 'phr.%'
    LIMIT 20
""")
rows = c.fetchall()
print(f'No POS: {len(rows)} shown')
for w, t in rows:
    print(f'  {w}: {t[:80]}')
db.close()
