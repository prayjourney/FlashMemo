import sqlite3

conn = sqlite3.connect('assets/dictionary.db')
cursor = conn.cursor()

cursor.execute("SELECT word, frequency, cefr_level FROM dict WHERE LOWER(word) = 'located'")
row = cursor.fetchone()
print(f'located in dict: {row}')

cursor.execute("SELECT word, frequency FROM dict WHERE frequency BETWEEN 43000 AND 44000 LIMIT 10")
for r in cursor.fetchall():
    print(r)

cursor.execute('SELECT COUNT(*) FROM dict')
print(f'Total: {cursor.fetchone()[0]}')

conn.close()
