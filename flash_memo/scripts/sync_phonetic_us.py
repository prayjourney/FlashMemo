import sqlite3
import json

DB_PATH = 'assets/dictionary.db'
JSON_PATH = 'assets/data/default_words.json'

conn = sqlite3.connect(DB_PATH)
c = conn.cursor()

c.execute("SELECT word, phonetic_us FROM dict WHERE phonetic_us IS NOT NULL AND phonetic_us != ''")
us_map = {row[0].lower(): row[1] for row in c.fetchall()}
conn.close()

print(f'DB has {len(us_map)} phonetic_us entries')

with open(JSON_PATH, 'r', encoding='utf-8') as f:
    words = json.load(f)

updated = 0
for w in words:
    term = w.get('term', '').lower()
    if term in us_map:
        w['phonetic_us'] = us_map[term]
        updated += 1

with open(JSON_PATH, 'w', encoding='utf-8') as f:
    json.dump(words, f, ensure_ascii=False, indent=2)

print(f'Updated {updated} / {len(words)} words with phonetic_us')
