import sqlite3

conn = sqlite3.connect('assets/dictionary.db')
cursor = conn.cursor()

# 按级别统计缺音标的词
cursor.execute('''
SELECT cefr_level, COUNT(*) 
FROM dict 
WHERE phonetic IS NULL OR phonetic = ''
GROUP BY cefr_level
ORDER BY cefr_level
''')
missing_by_level = cursor.fetchall()

print('缺音标的词（按CEFR级别）:')
total_missing = 0
for level, count in missing_by_level:
    print(f'  {level}: {count}')
    total_missing += count

print(f'\n总计缺音标: {total_missing}')

# 列出前30个缺音标的词
cursor.execute('''
SELECT word, cefr_level, frequency FROM dict 
WHERE phonetic IS NULL OR phonetic = ''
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
LIMIT 30
''')
print('\n前30个优先补充音标的词:')
for word, level, freq in cursor.fetchall():
    print(f'  [{level}] {word} (freq={freq})')

conn.close()
