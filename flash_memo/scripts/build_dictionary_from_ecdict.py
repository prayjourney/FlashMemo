import csv
import sqlite3
import json
import os
from datetime import datetime

ECDICT_CSV = 'temp/ecdict.csv'
DEFAULT_WORDS_JSON = 'assets/data/default_words.json'
OUTPUT_DB = 'assets/dictionary.db'
TARGET_COUNT = 50000

def load_default_words_cefr():
    """加载 default_words.json 中的 CEFR 等级映射"""
    with open(DEFAULT_WORDS_JSON, 'r', encoding='utf-8') as f:
        words = json.load(f)
    cefr_map = {}
    for w in words:
        term = w.get('term', '').lower()
        cefr = w.get('cefr_level', '')
        if term and cefr:
            cefr_map[term] = cefr
    print(f'Loaded {len(cefr_map)} CEFR mappings from default_words.json')
    return cefr_map

def get_composite_freq(row):
    """计算综合词频 (bnc + frq) / 2"""
    try:
        bnc = int(row.get('bnc', '0') or '0')
    except:
        bnc = 999999
    try:
        frq = int(row.get('frq', '0') or '0')
    except:
        frq = 999999
    # 取平均值，如果有一个为0，用另一个
    if bnc == 0 and frq == 0:
        return 999999
    if bnc == 0:
        return frq
    if frq == 0:
        return bnc
    return (bnc + frq) // 2

def infer_cefr(word_lower, composite_freq, oxford_val, collins_val, cefr_map):
    """推断 CEFR 等级"""
    # 1. 优先使用 default_words.json 中的已知等级
    if word_lower in cefr_map:
        return cefr_map[word_lower]

    # 2. Oxford 3000 但未在 default_words.json 中（可能是词组或变体）
    if oxford_val == '1':
        return 'a1'  # 保守标记为 a1

    # 3. 按综合词频推断
    if composite_freq <= 3000:
        return 'a1'
    elif composite_freq <= 6000:
        return 'a2'
    elif composite_freq <= 12000:
        return 'b1'
    elif composite_freq <= 25000:
        return 'b2'
    else:
        return 'c1'  # 超出 Oxford 3000 范围

def build_dictionary():
    print('=== Building Dictionary from ECDICT ===')

    # 1. 加载 CEFR 映射
    cefr_map = load_default_words_cefr()

    # 2. 读取并筛选 ECDICT 数据
    print('\nReading ECDICT data...')
    entries = []
    skipped_invalid = 0
    skipped_freq0 = 0

    with open(ECDICT_CSV, 'r', encoding='utf-8') as f:
        reader = csv.DictReader(f)
        for row in reader:
            word = row.get('word', '').strip()
            if not word or word.startswith('-') or word.startswith("'"):
                skipped_invalid += 1
                continue

            composite = get_composite_freq(row)
            if composite >= 999999:
                skipped_freq0 += 1
                continue

            entries.append({
                'word': word,
                'phonetic': row.get('phonetic', '').strip(),
                'definition': row.get('definition', '').strip(),
                'translation': row.get('translation', '').strip(),
                'oxford': row.get('oxford', '').strip(),
                'collins': row.get('collins', '').strip(),
                'tag': row.get('tag', '').strip(),
                'bnc': row.get('bnc', '').strip(),
                'frq': row.get('frq', '').strip(),
                'exchange': row.get('exchange', '').strip(),
                'composite_freq': composite,
            })

    print(f'  Total valid entries: {len(entries)}')
    print(f'  Skipped (invalid word): {skipped_invalid}')
    print(f'  Skipped (freq=0): {skipped_freq0}')

    # 3. 按综合词频排序，取前 5 万
    entries.sort(key=lambda x: x['composite_freq'])
    selected = entries[:TARGET_COUNT]
    print(f'\nSelected top {len(selected)} words by frequency')

    # 4. 统计词频分布
    freq_ranges = {'<=3k': 0, '3k-6k': 0, '6k-12k': 0, '12k-25k': 0, '>25k': 0}
    for e in selected:
        f = e['composite_freq']
        if f <= 3000:
            freq_ranges['<=3k'] += 1
        elif f <= 6000:
            freq_ranges['3k-6k'] += 1
        elif f <= 12000:
            freq_ranges['6k-12k'] += 1
        elif f <= 25000:
            freq_ranges['12k-25k'] += 1
        else:
            freq_ranges['>25k'] += 1
    print(f'  Frequency distribution: {freq_ranges}')

    # 5. 推断 CEFR 等级
    cefr_dist = {}
    for e in selected:
        word_lower = e['word'].lower()
        cefr = infer_cefr(word_lower, e['composite_freq'], e['oxford'], e['collins'], cefr_map)
        e['cefr_level'] = cefr
        cefr_dist[cefr] = cefr_dist.get(cefr, 0) + 1

    print(f'\nCEFR distribution:')
    for k in sorted(cefr_dist.keys()):
        print(f'  {k}: {cefr_dist[k]}')

    # 6. 生成 SQLite 数据库
    print(f'\nGenerating {OUTPUT_DB}...')

    # 备份旧数据库
    if os.path.exists(OUTPUT_DB):
        backup = OUTPUT_DB + '.backup.' + datetime.now().strftime('%Y%m%d_%H%M%S')
        os.rename(OUTPUT_DB, backup)
        print(f'  Backed up old DB to {backup}')

    conn = sqlite3.connect(OUTPUT_DB)
    cursor = conn.cursor()

    cursor.execute('''
        CREATE TABLE IF NOT EXISTS dict (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            word TEXT NOT NULL UNIQUE,
            phonetic TEXT,
            definition TEXT,
            translation TEXT,
            example TEXT,
            frequency INTEGER,
            cefr_level TEXT,
            tags TEXT,
            collins TEXT,
            oxford TEXT,
            create_time TEXT,
            update_time TEXT
        )
    ''')

    cursor.execute('DELETE FROM dict')

    now = datetime.now().isoformat()
    for i, e in enumerate(selected):
        cursor.execute('''
            INSERT INTO dict (word, phonetic, definition, translation, example, frequency,
                              cefr_level, tags, collins, oxford, create_time, update_time)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''', (
            e['word'],
            e['phonetic'],
            e['definition'],
            e['translation'],
            '',  # example 暂时为空，后续可补充
            e['composite_freq'],
            e['cefr_level'],
            e['tag'],
            e['collins'],
            e['oxford'],
            now,
            now
        ))

    conn.commit()

    # 7. 验证
    cursor.execute('SELECT COUNT(*) FROM dict')
    count = cursor.fetchone()[0]
    cursor.execute('SELECT COUNT(*) FROM dict WHERE cefr_level IS NOT NULL')
    has_cefr = cursor.fetchone()[0]
    cursor.execute('SELECT COUNT(*) FROM dict WHERE phonetic IS NOT NULL AND phonetic != ""')
    has_phonetic = cursor.fetchone()[0]
    cursor.execute('SELECT COUNT(*) FROM dict WHERE translation IS NOT NULL AND translation != ""')
    has_translation = cursor.fetchone()[0]

    print(f'\n=== Verification ===')
    print(f'  Total rows: {count}')
    print(f'  Has CEFR: {has_cefr}')
    print(f'  Has phonetic: {has_phonetic} ({has_phonetic/count*100:.1f}%)')
    print(f'  Has translation: {has_translation} ({has_translation/count*100:.1f}%)')

    # 样本
    print(f'\n=== Sample Entries ===')
    cursor.execute('SELECT word, phonetic, translation, frequency, cefr_level, oxford FROM dict LIMIT 5')
    for row in cursor.fetchall():
        print(f'  {row}')

    conn.close()
    print(f'\nDone! New dictionary saved to {OUTPUT_DB}')

if __name__ == '__main__':
    build_dictionary()
