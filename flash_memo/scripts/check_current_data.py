import sqlite3

conn = sqlite3.connect('assets/dictionary.db')
cursor = conn.cursor()

# 总词数
cursor.execute('SELECT COUNT(*) FROM dict')
total = cursor.fetchone()[0]

# 有音标的词数
cursor.execute("SELECT COUNT(*) FROM dict WHERE phonetic IS NOT NULL AND phonetic != ''")
has_phonetic = cursor.fetchone()[0]

# 有例句的词数
cursor.execute("SELECT COUNT(*) FROM dict WHERE example IS NOT NULL AND example != ''")
has_example = cursor.fetchone()[0]

# 按CEFR级别看例句覆盖
cursor.execute('''
SELECT cefr_level, COUNT(*) as total, 
SUM(CASE WHEN example IS NOT NULL AND example != '' THEN 1 ELSE 0 END) as has_ex
FROM dict 
GROUP BY cefr_level
ORDER BY cefr_level
''')
by_cefr = cursor.fetchall()

print(f'总词数: {total}')
print(f'有音标: {has_phonetic} ({has_phonetic/total*100:.1f}%)')
print(f'有例句: {has_example} ({has_example/total*100:.1f}%)')
print()
print('按CEFR级别例句覆盖:')
for level, t, h in by_cefr:
    pct = h/t*100 if t > 0 else 0
    print(f'  {level}: {h}/{t} ({pct:.1f}%)')

conn.close()
