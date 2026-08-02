import sqlite3

conn = sqlite3.connect('assets/dictionary.db')
cursor = conn.cursor()

# 统计各种缺失情况
cursor.execute("SELECT COUNT(*) FROM dict WHERE (phonetic IS NULL OR phonetic = '') AND (phonetic_us IS NULL OR phonetic_us = '')")
both_missing = cursor.fetchone()[0]

cursor.execute("SELECT COUNT(*) FROM dict WHERE phonetic IS NOT NULL AND phonetic != '' AND (phonetic_us IS NULL OR phonetic_us = '')")
only_us_missing = cursor.fetchone()[0]

cursor.execute("SELECT COUNT(*) FROM dict WHERE phonetic IS NOT NULL AND phonetic != '' AND phonetic_us IS NOT NULL AND phonetic_us != ''")
both_have = cursor.fetchone()[0]

print(f'英音+美音都有: {both_have}')
print(f'只有英音，缺美音: {only_us_missing}')
print(f'两个都缺: {both_missing}')
print(f'总计: {both_have + only_us_missing + both_missing}')

conn.close()
