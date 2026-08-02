import sqlite3

conn = sqlite3.connect('assets/dictionary.db')
cursor = conn.cursor()

# 缺英音的
cursor.execute("SELECT word, cefr_level FROM dict WHERE phonetic IS NULL OR phonetic = '' LIMIT 20")
print('缺英音的前20个词:')
for w, l in cursor.fetchall():
    print(f'  [{l}] {w}')

print()

# 缺美音的
cursor.execute("SELECT word, cefr_level FROM dict WHERE phonetic_us IS NULL OR phonetic_us = '' LIMIT 20")
print('缺美音的前20个词:')
for w, l in cursor.fetchall():
    print(f'  [{l}] {w}')

conn.close()
