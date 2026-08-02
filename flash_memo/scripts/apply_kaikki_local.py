import sqlite3
import json
import time
import os

DB_PATH = 'assets/dictionary.db'
KAIKKI_PATH = r'C:\Users\zgy-io\Desktop\2\kaikki.org-dictionary-English.jsonl'

UK_TAGS = {'Received-Pronunciation', 'British', 'UK', 'England', 'RP'}
US_TAGS = {'General-American', 'US', 'American', 'USA'}


def get_needed_words():
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute("SELECT word FROM dict WHERE phonetic IS NULL OR phonetic = ''")
    need_uk = {row[0].lower() for row in cursor.fetchall()}
    cursor.execute("SELECT word FROM dict WHERE phonetic_us IS NULL OR phonetic_us = ''")
    need_us = {row[0].lower() for row in cursor.fetchall()}
    conn.close()
    return need_uk, need_us


def extract_ipa(sounds, target_tags):
    for s in sounds:
        if 'ipa' not in s:
            continue
        tags = set(s.get('tags', []))
        if tags & target_tags:
            ipa = s['ipa'].strip()
            if ipa.startswith('[') and ipa.endswith(']'):
                ipa = '/' + ipa[1:-1] + '/'
            if ipa.startswith('/') and ipa.endswith('/'):
                return ipa
    return None


def main():
    need_uk, need_us = get_needed_words()
    all_needed = need_uk | need_us
    print(f'需补英音: {len(need_uk)}, 需补美音: {len(need_us)}, 去重: {len(all_needed)}')

    if not os.path.exists(KAIKKI_PATH):
        print(f'文件不存在: {KAIKKI_PATH}')
        return

    file_size = os.path.getsize(KAIKKI_PATH)
    print(f'kaikki 文件大小: {file_size / 1024 / 1024 / 1024:.2f} GB')
    print('开始解析...')

    results = {}
    processed = 0
    matched = 0
    start_time = time.time()
    last_report = start_time

    with open(KAIKKI_PATH, 'r', encoding='utf-8') as f:
        while True:
            line = f.readline()
            if not line:
                break
            processed += 1
            if not line.strip():
                continue

            try:
                data = json.loads(line)
            except Exception:
                continue

            word = data.get('word', '').lower()
            if word not in all_needed:
                continue

            sounds = data.get('sounds', [])
            if not sounds:
                continue

            if word not in results:
                results[word] = {}

            if word in need_uk and 'uk' not in results[word]:
                uk_ipa = extract_ipa(sounds, UK_TAGS)
                if uk_ipa:
                    results[word]['uk'] = uk_ipa

            if word in need_us and 'us' not in results[word]:
                us_ipa = extract_ipa(sounds, US_TAGS)
                if us_ipa:
                    results[word]['us'] = us_ipa

            matched += 1

            now = time.time()
            if now - last_report >= 10:
                elapsed = now - start_time
                mb_read = f.tell() / 1024 / 1024
                speed = processed / elapsed
                progress = mb_read / (file_size / 1024 / 1024) * 100
                print(f'  已解析 {processed:,} 行 ({progress:.1f}%), 匹配 {matched}, 找到 {len(results)} 词, {speed:.0f} 行/秒')
                last_report = now

            if len(results) >= len(all_needed):
                print('所有需要的词都已找到，提前结束')
                break

    elapsed = time.time() - start_time
    print(f'\n解析完成: {processed:,} 行, 匹配 {matched}, 找到 {len(results)} 词, 耗时 {elapsed:.1f} 秒')

    has_uk = sum(1 for v in results.values() if 'uk' in v)
    has_us = sum(1 for v in results.values() if 'us' in v)
    print(f'有英音: {has_uk}, 有美音: {has_us}')

    print('\n写入数据库...')
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    updated_uk = 0
    updated_us = 0

    for word_lower, phonetics in results.items():
        uk = phonetics.get('uk')
        us = phonetics.get('us')
        if uk:
            cursor.execute(
                "UPDATE dict SET phonetic = ? WHERE LOWER(word) = ? AND (phonetic IS NULL OR phonetic = '')",
                (uk, word_lower)
            )
            updated_uk += cursor.rowcount
        if us:
            cursor.execute(
                "UPDATE dict SET phonetic_us = ? WHERE LOWER(word) = ? AND (phonetic_us IS NULL OR phonetic_us = '')",
                (us, word_lower)
            )
            updated_us += cursor.rowcount

    conn.commit()
    conn.close()
    print(f'更新完成: 英音 +{updated_uk}, 美音 +{updated_us}')


if __name__ == '__main__':
    main()
