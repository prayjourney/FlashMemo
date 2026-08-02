import sqlite3
import os

db_path = os.path.join(os.environ['USERPROFILE'], 'Documents', 'dictionary.db')
conn = sqlite3.connect(db_path)
cursor = conn.cursor()

cursor.execute('SELECT COUNT(*) FROM dict')
print('Total:', cursor.fetchone()[0])

cursor.execute("SELECT COUNT(*) FROM dict WHERE phonetic IS NOT NULL AND phonetic != ''")
print('UK:', cursor.fetchone()[0])

cursor.execute("SELECT COUNT(*) FROM dict WHERE phonetic_us IS NOT NULL AND phonetic_us != ''")
print('US:', cursor.fetchone()[0])

conn.close()
