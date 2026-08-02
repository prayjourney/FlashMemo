import sqlite3

conn = sqlite3.connect('assets/dictionary.db')
c = conn.cursor()

c.execute('SELECT COUNT(*) FROM dict')
total = c.fetchone()[0]

c.execute("SELECT COUNT(*) FROM dict WHERE example IS NOT NULL AND example != ''")
examples = c.fetchone()[0]

c.execute('SELECT COUNT(*) FROM dict WHERE phonetic IS NOT NULL AND phonetic != ""')
uk = c.fetchone()[0]

c.execute('SELECT COUNT(*) FROM dict WHERE phonetic_us IS NOT NULL AND phonetic_us != ""')
us = c.fetchone()[0]

conn.close()

print(f'总词条: {total}')
print(f'例句: {examples} / {total} ({examples/total*100:.1f}%)')
print(f'英音: {uk} / {total} ({uk/total*100:.1f}%)')
print(f'美音: {us} / {total} ({us/total*100:.1f}%)')
