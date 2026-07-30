import sqlite3

conn = sqlite3.connect('assets/dictionary.db')
cursor = conn.cursor()

# 查看表结构
cursor.execute("SELECT name FROM sqlite_master WHERE type='table'")
print('表:', [r[0] for r in cursor.fetchall()])

# 查看dict表结构
cursor.execute('PRAGMA table_info(dict)')
columns = cursor.fetchall()
print('字段:', [c[1] for c in columns])

# 查看总词数
cursor.execute('SELECT COUNT(*) FROM dict')
print('总词数:', cursor.fetchone()[0])

# 查看前3条
cursor.execute('SELECT word, phonetic, translation, example, frequency FROM dict LIMIT 3')
for row in cursor.fetchall():
    print(row)

# 查看frequency分布
cursor.execute('SELECT frequency, COUNT(*) FROM dict GROUP BY frequency ORDER BY frequency DESC LIMIT 10')
print('frequency分布:', cursor.fetchall())

# 查看有example的词数
cursor.execute("SELECT COUNT(*) FROM dict WHERE example IS NOT NULL AND example != ''")
print('有example的词数:', cursor.fetchone()[0])

conn.close()
