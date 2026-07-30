import sqlite3
import json
import csv

# 读取两个TSV文件
words_data = {}
for filepath in ['oxford3000_batch1.tsv', 'oxford3000_batch2.tsv']:
    with open(filepath, 'r', encoding='utf-8') as f:
        reader = csv.reader(f, delimiter='\t')
        for row in reader:
            if len(row) >= 2:
                word = row[0].strip().lower()
                cefr = row[1].strip().lower()
                words_data[word] = cefr

print(f"Total Oxford 3000 words: {len(words_data)}")

# 连接数据库
conn = sqlite3.connect('../assets/dictionary.db')
cursor = conn.cursor()

# 查询所有dict数据
cursor.execute("SELECT word, phonetic, definition, translation, example FROM dict")
dict_data = {}
for row in cursor.fetchall():
    word = row[0].lower().strip()
    dict_data[word] = {
        'phonetic': row[1] or '',
        'definition_en': row[2] or '',
        'translation': row[3] or '',
        'example': row[4] or ''
    }

conn.close()

# CEFR等级映射到数字难度
cefr_to_num = {
    'a1': 1, 'a2': 2, 'b1': 3, 'b2': 4, 'c1': 5, 'c2': 6
}

# 生成JSON
matched = 0
unmatched = []
output = []

for word, cefr in words_data.items():
    if word in dict_data:
        matched += 1
        d = dict_data[word]
        
        # 使用 translation 作为中文释义
        translation = d['translation'].strip()
        
        # 如果 translation 为空，尝试用 definition_en
        if not translation:
            translation = d['definition_en'].strip()
        
        # 处理音标
        phonetic = d['phonetic'].strip()
        
        # 如果音标字段包含分号，可能是英美音标合并，拆分
        phonetic_us = ''
        if ';' in phonetic:
            parts = phonetic.split(';')
            phonetic = parts[0].strip()
            phonetic_us = parts[1].strip() if len(parts) > 1 else ''
        
        entry = {
            'term': word,
            'phonetic': phonetic,
            'phonetic_us': phonetic_us,
            'definition': translation,
            'definition_easy': translation,    # 后续可细化
            'definition_medium': translation,  # 后续可细化
            'definition_hard': translation,    # 后续可细化
            'example_sentence': d['example'].strip(),
            'example_sentence_easy': d['example'].strip(),
            'example_sentence_medium': d['example'].strip(),
            'example_sentence_hard': d['example'].strip(),
            'cefr_level': cefr,
            'word_difficulty': cefr_to_num.get(cefr, 1)
        }
        output.append(entry)
    else:
        unmatched.append(word)

print(f"Matched: {matched}/{len(words_data)}")
print(f"Unmatched: {len(unmatched)}")
if unmatched:
    print(f"First 20 unmatched: {unmatched[:20]}")

# 按word_difficulty排序，然后按字母排序
output.sort(key=lambda x: (x['word_difficulty'], x['term']))

# 保存JSON
with open('../assets/data/default_words.json', 'w', encoding='utf-8') as f:
    json.dump(output, f, ensure_ascii=False, indent=2)

print(f"Saved {len(output)} words to default_words.json")
