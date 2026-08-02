import sqlite3
import json

DB_PATH = 'assets/dictionary.db'
JSON_PATH = 'assets/data/default_words.json'

conn = sqlite3.connect(DB_PATH)
cursor = conn.cursor()

cursor.execute("SELECT word, example FROM dict WHERE example IS NOT NULL AND example != ''")
examples = {row[0].lower(): row[1] for row in cursor.fetchall()}
conn.close()

print(f'DB has {len(examples)} examples')

with open(JSON_PATH, 'r', encoding='utf-8') as f:
    words = json.load(f)

updated = 0
for w in words:
    term = w.get('term', '').lower()
    if term in examples:
        w['example_sentence'] = examples[term]
        w['example_easy'] = ''
        w['example_hard'] = ''
        updated += 1

with open(JSON_PATH, 'w', encoding='utf-8') as f:
    json.dump(words, f, ensure_ascii=False, indent=2)

print(f'Updated {updated} / {len(words)} words in default_words.json')
