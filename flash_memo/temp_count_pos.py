import sqlite3
db = sqlite3.connect('assets/dictionary.db')
c = db.cursor()
for prefix in ['v.', 'adv.', 'prep.', 'adj.', 'phr.', 'n.', 'vt.', 'vi.']:
    c.execute(f"SELECT COUNT(*) FROM dict WHERE word LIKE '% %' AND translation LIKE '{prefix} %'")
    count = c.fetchone()[0]
    print(f'{prefix:6s}: {count}')
db.close()
