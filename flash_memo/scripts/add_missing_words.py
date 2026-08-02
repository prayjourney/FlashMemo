import csv
import sqlite3
import json
from datetime import datetime

DB_PATH = 'assets/dictionary.db'
JSON_PATH = 'assets/data/default_words.json'
ECDICT_CSV = 'temp/ecdict.csv'

missing_words = ['cannot', 'dvd', 'email', 't-shirt', 'based', 'smartphone', 'latest', 'located', 'old-fashioned', 'long-term']

# Load ECDICT data for missing words
ecdict_data = {}
with open(ECDICT_CSV, 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        w = row.get('word', '').lower().strip()
        if w in missing_words:
            ecdict_data[w] = row

# Load CEFR from default_words.json
with open(JSON_PATH, 'r', encoding='utf-8') as f:
    default_words = json.load(f)

cefr_map = {}
example_map = {}
for w in default_words:
    term = w.get('term', '').lower()
    cefr = w.get('cefr_level', '')
    ex = w.get('example_sentence', '')
    if ex and ex.strip():
        en_part = ex.split('\n')[0].strip()
        example_map[term] = en_part
    if term and cefr:
        cefr_map[term] = cefr

# Connect to DB
conn = sqlite3.connect(DB_PATH)
cursor = conn.cursor()

now = datetime.now().isoformat()
added = 0

for word in missing_words:
    row = ecdict_data.get(word)
    if not row:
        print(f'WARNING: {word} not found in ECDICT')
        continue

    # Calculate composite freq
    try:
        bnc = int(row.get('bnc', '0') or '0')
    except:
        bnc = 0
    try:
        frq = int(row.get('frq', '0') or '0')
    except:
        frq = 0

    if bnc == 0 and frq == 0:
        composite = 99999  # Assign a high freq so they are included
    elif bnc == 0:
        composite = frq
    elif frq == 0:
        composite = bnc
    else:
        composite = (bnc + frq) // 2

    cefr = cefr_map.get(word, 'a1')
    example = example_map.get(word, '')

    cursor.execute('''
        INSERT OR REPLACE INTO dict (word, phonetic, definition, translation, example, frequency,
                                       cefr_level, tags, collins, oxford, create_time, update_time)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''', (
        row.get('word', word),
        row.get('phonetic', '').strip(),
        row.get('definition', '').strip(),
        row.get('translation', '').strip(),
        example,
        composite,
        cefr,
        row.get('tag', '').strip(),
        row.get('collins', '').strip(),
        row.get('oxford', '').strip(),
        now,
        now
    ))
    added += 1
    print(f'Added: {word} (freq={composite}, cefr={cefr})')

conn.commit()

# Verify
cursor.execute('SELECT COUNT(*) FROM dict')
total = cursor.fetchone()[0]
cursor.execute("SELECT COUNT(*) FROM dict WHERE example IS NOT NULL AND example != ''")
has_example = cursor.fetchone()[0]

print(f'\nTotal in dict: {total}')
print(f'With example: {has_example}')

conn.close()
