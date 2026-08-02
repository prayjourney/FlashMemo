import sqlite3

conn = sqlite3.connect('assets/dictionary.db')
cursor = conn.cursor()

print('='*55)
print('FlashMemo 词库数据最终状态')
print('='*55)

# 总词数
cursor.execute('SELECT COUNT(*) FROM dict')
total = cursor.fetchone()[0]
print(f'\n总词条数: {total:,}')

# 音标
cursor.execute("SELECT COUNT(*) FROM dict WHERE phonetic IS NOT NULL AND phonetic != ''")
uk = cursor.fetchone()[0]
cursor.execute("SELECT COUNT(*) FROM dict WHERE phonetic_us IS NOT NULL AND phonetic_us != ''")
us = cursor.fetchone()[0]
cursor.execute("SELECT COUNT(*) FROM dict WHERE (phonetic IS NOT NULL AND phonetic != '') AND (phonetic_us IS NOT NULL AND phonetic_us != '')")
both = cursor.fetchone()[0]

print(f'\n【音标覆盖】')
print(f'  英音: {uk:,} / {total:,} ({uk/total*100:.1f}%)')
print(f'  美音: {us:,} / {total:,} ({us/total*100:.1f}%)')
print(f'  双音标: {both:,} / {total:,} ({both/total*100:.1f}%)')

# 例句
cursor.execute("SELECT COUNT(*) FROM dict WHERE example IS NOT NULL AND example != ''")
ex = cursor.fetchone()[0]
print(f'\n【例句覆盖】')
print(f'  总计: {ex:,} / {total:,} ({ex/total*100:.1f}%)')

# 按CEFR级别
cursor.execute('''
SELECT cefr_level, COUNT(*) as total,
SUM(CASE WHEN phonetic IS NOT NULL AND phonetic != '' THEN 1 ELSE 0 END) as uk,
SUM(CASE WHEN phonetic_us IS NOT NULL AND phonetic_us != '' THEN 1 ELSE 0 END) as us,
SUM(CASE WHEN example IS NOT NULL AND example != '' THEN 1 ELSE 0 END) as ex
FROM dict GROUP BY cefr_level ORDER BY cefr_level
''')

print(f'\n【按 CEFR 级别详细】')
print(f'  {"级别":<6}{"总数":>8}{"英音":>8}{"美音":>8}{"例句":>8}')
print(f'  {"------":<6}{"------":>8}{"------":>8}{"------":>8}{"------":>8}')
for level, t, u, s, e in cursor.fetchall():
    print(f'  {level:<6}{t:>8}{u:>8}{s:>8}{e:>8}')

conn.close()
print(f'\n{"="*55}')
