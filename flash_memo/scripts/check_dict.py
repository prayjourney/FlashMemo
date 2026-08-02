import sqlite3
import os

DB_PATH = 'assets/dictionary.db'

if not os.path.exists(DB_PATH):
    print(f'DB not found: {DB_PATH}')
    exit(1)

conn = sqlite3.connect(DB_PATH)
cursor = conn.cursor()

cursor.execute("SELECT name FROM sqlite_master WHERE type='table'")
print('Tables:', [r[0] for r in cursor.fetchall()])

cursor.execute('PRAGMA table_info(dict)')
print('Columns:', [(r[1], r[2]) for r in cursor.fetchall()])

cursor.execute('SELECT COUNT(*) FROM dict')
print('Total rows:', cursor.fetchone()[0])

cursor.execute('SELECT word, phonetic, translation, example FROM dict LIMIT 5')
for row in cursor.fetchall():
    print(row)

conn.close()
