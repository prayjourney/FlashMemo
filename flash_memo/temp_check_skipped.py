import sqlite3
db = sqlite3.connect('assets/dictionary.db')
c = db.cursor()
c.execute("SELECT word, translation FROM dict WHERE word LIKE '% %' AND (translation LIKE 'n.%' OR translation LIKE 'v.%' OR translation LIKE 'vt.%' OR translation LIKE 'vi.%' OR translation LIKE 'adj.%' OR translation LIKE 'adv.%' OR translation LIKE 'prep.%')")
rows = c.fetchall()
print(f'Skipped (already had POS): {len(rows)}')
for w, t in rows[:10]:
    print(f'  {w}: {t[:60]}')
db.close()
