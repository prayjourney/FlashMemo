import sqlite3
import json
import os

DB_PATH = 'assets/dictionary.db'
JSON_PATH = 'assets/data/default_words.json'

print('=== 内置词典 dictionary.db ===')
conn = sqlite3.connect(DB_PATH)
c = conn.cursor()

c.execute('SELECT COUNT(*) FROM dict')
total = c.fetchone()[0]

c.execute("SELECT COUNT(*) FROM dict WHERE phonetic IS NOT NULL AND phonetic != ''")
uk = c.fetchone()[0]

c.execute("SELECT COUNT(*) FROM dict WHERE phonetic_us IS NOT NULL AND phonetic_us != ''")
us = c.fetchone()[0]

c.execute("SELECT COUNT(*) FROM dict WHERE example IS NOT NULL AND example != ''")
examples = c.fetchone()[0]

c.execute("SELECT COUNT(*) FROM dict WHERE cefr_level IS NOT NULL AND cefr_level != ''")
cefr = c.fetchone()[0]

c.execute("SELECT COUNT(*) FROM dict WHERE definition IS NOT NULL AND definition != ''")
defs = c.fetchone()[0]

c.execute("SELECT COUNT(*) FROM dict WHERE translation IS NOT NULL AND translation != ''")
trans = c.fetchone()[0]

conn.close()

print(f'  总词条:    {total}')
print(f'  英音:      {uk} ({uk/total*100:.1f}%)')
print(f'  美音:      {us} ({us/total*100:.1f}%)')
print(f'  例句:      {examples} ({examples/total*100:.1f}%)')
print(f'  CEFR分级:  {cefr} ({cefr/total*100:.1f}%)')
print(f'  英文释义:  {defs} ({defs/total*100:.1f}%)')
print(f'  中文翻译:  {trans} ({trans/total*100:.1f}%)')

print()
print('=== 默认单词本 default_words.json ===')
with open(JSON_PATH, 'r', encoding='utf-8') as f:
    words = json.load(f)

has_phonetic = sum(1 for w in words if w.get('phonetic'))
has_phonetic_us = sum(1 for w in words if w.get('phonetic_us'))
has_example = sum(1 for w in words if w.get('example_sentence'))
has_def = sum(1 for w in words if w.get('definition'))
has_cefr = sum(1 for w in words if w.get('cefr_level'))

print(f'  总词条:    {len(words)}')
print(f'  英音:      {has_phonetic} ({has_phonetic/len(words)*100:.1f}%)')
print(f'  美音:      {has_phonetic_us} ({has_phonetic_us/len(words)*100:.1f}%)')
print(f'  例句:      {has_example} ({has_example/len(words)*100:.1f}%)')
print(f'  释义:      {has_def} ({has_def/len(words)*100:.1f}%)')
print(f'  CEFR分级:  {has_cefr} ({has_cefr/len(words)*100:.1f}%)')

# 显示文件大小
db_size = os.path.getsize(DB_PATH) / 1024 / 1024
json_size = os.path.getsize(JSON_PATH) / 1024 / 1024
print()
print(f'  dictionary.db:   {db_size:.2f} MB')
print(f'  default_words.json: {json_size:.2f} MB')
