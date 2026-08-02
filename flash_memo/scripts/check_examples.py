import sqlite3
import json

# Check dictionary.db
conn = sqlite3.connect('assets/dictionary.db')
cursor = conn.cursor()

cursor.execute("SELECT COUNT(*) FROM dict WHERE example IS NOT NULL AND example != ''")
has_example = cursor.fetchone()[0]

cursor.execute('SELECT COUNT(*) FROM dict')
total = cursor.fetchone()[0]

print(f'dictionary.db: {has_example}/{total} 有条目含例句 ({has_example/total*100:.1f}%)')

cursor.execute("SELECT word, example FROM dict WHERE example != '' LIMIT 3")
for row in cursor.fetchall():
    word, ex = row
    print(f'  {word}: {ex[:60]}...')

conn.close()

print()

# Check default_words.json
with open('assets/data/default_words.json', 'r', encoding='utf-8') as f:
    words = json.load(f)

has_ex = sum(1 for w in words if w.get('example_sentence', '').strip())
total = len(words)
print(f'default_words.json: {has_ex}/{total} 有条目含例句 ({has_ex/total*100:.1f}%)')

for w in words[:3]:
    ex = w.get('example_sentence', '')
    en = ex.split('\n')[0] if ex else '(empty)'
    print(f"  {w['term']}: {en[:60]}...")
