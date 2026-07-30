import sqlite3
import json
import csv
import re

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

# 连接数据库
conn = sqlite3.connect('../assets/dictionary.db')
cursor = conn.cursor()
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

suffixes = ['ing', 'ed', 'er', 'est', 'ly', 'ness', 'ment', 'tion', 'sion', 'ity', 'ful', 'less', 'able', 'ible', 'al', 'ial', 'ic', 'ical', 'ous', 'ious', 'ive', 'ize', 'ise', 'en', 'ify', 'wards', 'ward', 'dom', 'ship', 'ism', 'ist', 'age', 'ure', 'ance', 'ence', 'ant', 'ent', 'y', 's']

def find_stem_match(word, dict_data):
    for suffix in suffixes:
        if word.endswith(suffix) and len(word) > len(suffix) + 2:
            stem = word[:-len(suffix)]
            if len(stem) > 2 and stem[-1] == stem[-2]:
                stem = stem[:-1]
            if stem.endswith('i'):
                alt = stem[:-1] + 'y'
                if alt in dict_data:
                    return alt, dict_data[alt]
            if stem in dict_data:
                return stem, dict_data[stem]
    return None, None

def find_match(word, dict_data):
    if word in dict_data:
        return word, dict_data[word], 'direct'
    no_hyphen = word.replace('-', '').replace("'", '')
    if no_hyphen in dict_data:
        return no_hyphen, dict_data[no_hyphen], 'no_hyphen'
    if '-' in word:
        first = word.split('-')[0]
        if first in dict_data:
            return first, dict_data[first], 'first_part'
    if word.endswith('ise') and (word[:-3] + 'ize') in dict_data:
        w = word[:-3] + 'ize'
        return w, dict_data[w], 'british_american'
    if word.endswith('yse') and (word[:-3] + 'yze') in dict_data:
        w = word[:-3] + 'yze'
        return w, dict_data[w], 'british_american'
    if word.endswith('re') and (word[:-2] + 'er') in dict_data:
        w = word[:-2] + 'er'
        return w, dict_data[w], 'british_american'
    stem, data = find_stem_match(word, dict_data)
    if data:
        return stem, data, 'stem'
    return None, None, None

cefr_to_num = {'a1': 1, 'a2': 2, 'b1': 3, 'b2': 4, 'c1': 5, 'c2': 6}

output = []
for word, cefr in words_data.items():
    match_word, data, method = find_match(word, dict_data)
    if data:
        translation = data['translation'].strip()
        if not translation:
            translation = data['definition_en'].strip()
        phonetic = data['phonetic'].strip()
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
            'definition_easy': translation,
            'definition_hard': translation,
            'example_sentence': data['example'].strip(),
            'example_easy': data['example'].strip(),
            'example_hard': data['example'].strip(),
            'cefr_level': cefr,
            'word_difficulty': cefr_to_num.get(cefr, 1)
        }
        output.append(entry)
    else:
        output.append({
            'term': word,
            'phonetic': '',
            'phonetic_us': '',
            'definition': '',
            'definition_easy': '',
            'definition_hard': '',
            'example_sentence': '',
            'example_easy': '',
            'example_hard': '',
            'cefr_level': cefr,
            'word_difficulty': cefr_to_num.get(cefr, 1)
        })

output.sort(key=lambda x: (x['word_difficulty'], x['term']))

with open('../assets/data/default_words.json', 'w', encoding='utf-8') as f:
    json.dump(output, f, ensure_ascii=False, indent=2)

print(f"Saved {len(output)} words to default_words.json")
