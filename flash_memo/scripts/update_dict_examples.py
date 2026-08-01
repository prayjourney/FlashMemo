import json
import sqlite3
import os

DATA_FILE = 'assets/data/default_words.json'
DB_FILE = 'assets/dictionary.db'

def main():
    print(f"Loading words from {DATA_FILE}...")
    with open(DATA_FILE, 'r', encoding='utf-8') as f:
        words = json.load(f)

    # 构建 word -> example 映射
    examples = {}
    for entry in words:
        term = entry['term']
        ex = entry.get('example_sentence', '')
        if ex and ex.strip():
            # 只取英文部分（换行符前）存入 dictionary.db
            en_part = ex.split('\n')[0].strip()
            examples[term.lower()] = en_part

    print(f"Words with examples: {len(examples)}")

    # 更新数据库
    conn = sqlite3.connect(DB_FILE)
    cursor = conn.cursor()

    updated = 0
    skipped = 0
    for word_lower, example in examples.items():
        cursor.execute("UPDATE dict SET example = ? WHERE LOWER(word) = ?", (example, word_lower))
        if cursor.rowcount > 0:
            updated += 1
        else:
            skipped += 1

    conn.commit()
    conn.close()

    print(f"Updated {updated} rows in dictionary.db")
    print(f"Skipped {skipped} words (not found in dict table)")

if __name__ == '__main__':
    main()
