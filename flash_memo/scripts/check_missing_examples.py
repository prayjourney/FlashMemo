import sqlite3

conn = sqlite3.connect('assets/dictionary.db')
cursor = conn.cursor()

# 按级别统计缺例句的词
cursor.execute('''
SELECT cefr_level, COUNT(*) 
FROM dict 
WHERE example IS NULL OR example = ''
GROUP BY cefr_level
ORDER BY cefr_level
''')
missing_by_level = cursor.fetchall()

print('缺例句的词（按CEFR级别）:')
total_missing = 0
for level, count in missing_by_level:
    print(f'  {level}: {count}')
    total_missing += count

print(f'\n总计缺例句: {total_missing}')

# 列出前20个缺例句的词看看
cursor.execute('''
SELECT word, cefr_level FROM dict 
WHERE example IS NULL OR example = ''
ORDER BY 
  CASE cefr_level 
    WHEN 'a1' THEN 1
    WHEN 'a2' THEN 2
    WHEN 'b1' THEN 3
    WHEN 'b2' THEN 4
    WHEN 'c1' THEN 5
    ELSE 6
  END,
  frequency DESC
LIMIT 20
''')
print('\n前20个优先补充的词:')
for word, level in cursor.fetchall():
    print(f'  [{level}] {word}')

conn.close()
