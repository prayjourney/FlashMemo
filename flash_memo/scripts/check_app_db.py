import sqlite3

conn = sqlite3.connect('C:/Users/zgy-io/Documents/app.db')
cursor = conn.cursor()

# 检查表结构
cursor.execute("SELECT name FROM sqlite_master WHERE type='table'")
tables = [r[0] for r in cursor.fetchall()]
print('Tables:', tables)

# 检查words表的列
cursor.execute('PRAGMA table_info(words)')
cols = [r[1] for r in cursor.fetchall()]
print(f'Words columns: {cols}')

# 检查默认单词本的单词数和例句
cursor.execute('SELECT COUNT(*) FROM words')
count = cursor.fetchone()[0]
print(f'Words count: {count}')

# 看几个具体单词的例句字段
cursor.execute('SELECT term, example_sentence, example_easy, example_hard FROM words LIMIT 5')
for row in cursor.fetchall():
    term, ex, easy, hard = row
    ex_str = ex if ex else '(empty)'
    easy_str = easy if easy else '(empty)'
    hard_str = hard if hard else '(empty)'
    print(f'{term}: sentence={ex_str[:50]}, easy={easy_str[:50]}, hard={hard_str[:50]}')

# 统计有例句的比例
cursor.execute('SELECT COUNT(*) FROM words WHERE example_sentence IS NOT NULL AND example_sentence != ""')
has_ex = cursor.fetchone()[0]
print(f'Words with example_sentence: {has_ex}/{count}')

conn.close()
