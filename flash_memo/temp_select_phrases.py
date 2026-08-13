import sqlite3, json, random

db = sqlite3.connect('assets/dictionary.db')
c = db.cursor()

# 优先选取有例句的 a2/b1 词组，按词长排序（短的更常用）
c.execute("""
    SELECT word, phonetic_us, translation, phonetic, cefr_level, example
    FROM dict
    WHERE word LIKE '% %' AND cefr_level IN ('a2','b1')
      AND example IS NOT NULL AND example != ''
    ORDER BY LENGTH(word), word
    LIMIT 200
""")
primary = c.fetchall()

# 再补充有例句的 b2/c1 词组
c.execute("""
    SELECT word, phonetic_us, translation, phonetic, cefr_level, example
    FROM dict
    WHERE word LIKE '% %' AND cefr_level IN ('b2','c1')
      AND example IS NOT NULL AND example != ''
      AND word NOT IN (SELECT word FROM dict WHERE word LIKE '% %' AND cefr_level IN ('a2','b1'))
    ORDER BY LENGTH(word), word
    LIMIT 50
""")
secondary = c.fetchall()

# 最后补充无例句的 a2/b1 词组
c.execute("""
    SELECT word, phonetic_us, translation, phonetic, cefr_level, example
    FROM dict
    WHERE word LIKE '% %' AND cefr_level IN ('a2','b1')
      AND (example IS NULL OR example = '')
      AND word NOT IN (
          SELECT word FROM dict WHERE word LIKE '% %' AND cefr_level IN ('a2','b1') AND example IS NOT NULL AND example != ''
          UNION
          SELECT word FROM dict WHERE word LIKE '% %' AND cefr_level IN ('b2','c1') AND example IS NOT NULL AND example != ''
      )
    ORDER BY LENGTH(word), word
    LIMIT 50
""")
tertiary = c.fetchall()

selected = primary + secondary + tertiary
print(f'Primary (a2/b1 with example): {len(primary)}')
print(f'Secondary (b2/c1 with example): {len(secondary)}')
print(f'Tertiary (a2/b1 no example): {len(tertiary)}')
print(f'Total: {len(selected)}')

# 转换为 default_words.json 格式
items = []
for row in selected:
    word, phonetic_us, translation, phonetic, cefr, example = row
    example = example or ''
    # 取例句的第一行作为 example_sentence
    ex_first = example.split('\n')[0] if example else ''
    items.append({
        "term": word,
        "phonetic": phonetic or '',
        "phonetic_us": phonetic_us or '',
        "definition": translation or '',
        "definition_easy": translation or '',
        "definition_hard": translation or '',
        "example_sentence": ex_first,
        "example_easy": '',
        "example_hard": '',
        "cefr_level": cefr or 'b1',
        "word_difficulty": {"a2": 2, "b1": 3, "b2": 4, "c1": 5}.get(cefr, 3)
    })

# 写入临时文件
with open('temp_phrases_for_default.json', 'w', encoding='utf-8') as f:
    json.dump(items, f, ensure_ascii=False, indent=2)

print('\nDone. Written to temp_phrases_for_default.json')

db.close()
