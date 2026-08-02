import sqlite3
import os

DB_PATH = 'assets/dictionary.db'

if not os.path.exists(DB_PATH):
    print(f'DB not found: {DB_PATH}')
    exit(1)

conn = sqlite3.connect(DB_PATH)
cursor = conn.cursor()

print('=== Table Structure ===')
cursor.execute('PRAGMA table_info(dict)')
for r in cursor.fetchall():
    print(f'  {r}')

print(f'\n=== Total Rows ===')
cursor.execute('SELECT COUNT(*) FROM dict')
print(f'  Total: {cursor.fetchone()[0]}')

print('\n=== Sample Rows ===')
cursor.execute('SELECT * FROM dict LIMIT 3')
for row in cursor.fetchall():
    print(f'  {row}')

print('\n=== Field Coverage ===')
fields = ['phonetic', 'definition', 'translation', 'example', 'oxford3000', 'tag', 'collins', 'bnc', 'frq']
for field in fields:
    cursor.execute(f"SELECT COUNT(*) FROM dict WHERE {field} IS NOT NULL AND {field} != ''")
    count = cursor.fetchone()[0]
    print(f'  {field}: {count}')

conn.close()
