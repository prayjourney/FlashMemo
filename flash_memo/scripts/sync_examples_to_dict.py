import sqlite3
import json

DB_PATH = 'assets/dictionary.db'
JSON_PATH = 'assets/data/default_words.json'

conn = sqlite3.connect(DB_PATH)
cursor = conn.cursor()

# Load default_words.json examples
with open(JSON_PATH, 'r', encoding='utf-8') as f:
    words = json.load(f)

examples = {}
for w in words:
    term = w.get('term', '').lower()
    ex = w.get('example_sentence', '')
    if ex and ex.strip():
        # 只取英文部分
        en_part = ex.split('\n')[0].strip()
        examples[term] = en_part

print(f'Loaded {len(examples)} examples from default_words.json')

# Update dictionary.db
updated = 0
not_found = []
for term, example in examples.items():
    cursor.execute('UPDATE dict SET example = ? WHERE LOWER(word) = ?', (example, term))
    if cursor.rowcount > 0:
        updated += 1
    else:
        not_found.append(term)

conn.commit()

# Verify
cursor.execute("SELECT COUNT(*) FROM dict WHERE example IS NOT NULL AND example != ''")
has_example = cursor.fetchone()[0]

print(f'\nUpdated {updated} rows')
print(f'Not found: {len(not_found)} words')
if not_found:
    print(f'  Missing: {not_found}')
print(f'Total with example in dict: {has_example}')

conn.close()
