import sqlite3
db = sqlite3.connect('assets/dictionary.db')
c = db.cursor()
c.execute("SELECT word, translation FROM dict WHERE word LIKE '% %' AND translation LIKE 'phr. %' LIMIT 30")
for w, t in c.fetchall():
    print(f'{w:30s} -> {t[:60]}')
print(f'\nTotal phr.: ', end='')
c.execute("SELECT COUNT(*) FROM dict WHERE word LIKE '% %' AND translation LIKE 'phr. %'")
print(c.fetchone()[0])
db.close()
