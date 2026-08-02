import sqlite3

conn = sqlite3.connect('assets/dictionary.db')
cursor = conn.cursor()

cursor.execute("SELECT word, cefr_level FROM dict WHERE phonetic IS NULL OR phonetic = '' ORDER BY frequency DESC LIMIT 30")
print('缺英音的前30个词（按词频）:')
for w, l in cursor.fetchall():
    print(f'  [{l}] {w}')

conn.close()
