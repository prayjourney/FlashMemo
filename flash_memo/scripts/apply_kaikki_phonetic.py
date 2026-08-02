import sqlite3
import requests
import json
import time

DB_PATH = 'assets/dictionary.db'
KAIKKI_URL = 'https://kaikki.org/dictionary/English/kaikki.org-dictionary-English.jsonl'

# 英音标签优先级
UK_TAGS = {'Received-Pronunciation', 'British', 'UK', 'England', 'RP'}
# 美音标签优先级
US_TAGS = {'General-American', 'US', 'American', 'USA'}


def get_needed_words():
    """从数据库获取需要补音标的词"""
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()

    cursor.execute("SELECT word FROM dict WHERE phonetic IS NULL OR phonetic = ''")
    need_uk = {row[0].lower() for row in cursor.fetchall()}

    cursor.execute("SELECT word FROM dict WHERE phonetic_us IS NULL OR phonetic_us = ''")
    need_us = {row[0].lower() for row in cursor.fetchall()}

    conn.close()
    return need_uk, need_us


def extract_ipa(sounds, target_tags):
    """从 sounds 数组中提取匹配 target_tags 的 IPA"""
    for s in sounds:
        if 'ipa' not in s:
            continue
        tags = set(s.get('tags', []))
        if tags & target_tags:
            ipa = s['ipa']
            # 清理格式：去掉方括号，统一用斜杠
            ipa = ipa.strip()
            if ipa.startswith('[') and ipa.endswith(']'):
                ipa = '/' + ipa[1:-1] + '/'
            if ipa.startswith('/') and ipa.endswith('/'):
                return ipa
    return None


def main():
    need_uk, need_us = get_needed_words()
    all_needed = need_uk | need_us

    print(f'需要补英音: {len(need_uk)} 词')
    print(f'需要补美音: {len(need_us)} 词')
    print(f'去重后需处理: {len(all_needed)} 词')
    print(f'\n开始 stream 下载 kaikki 数据 (~475MB)...')

    results = {}  # word_lower -> {'uk': ..., 'us': ...}
    processed = 0
    matched = 0
    start_time = time.time()

    resp = requests.get(KAIKKI_URL, stream=True, timeout=60)
    for line in resp.iter_lines():
        if not line:
            continue

        try:
            data = json.loads(line.decode('utf-8'))
        except Exception:
            continue

        word = data.get('word', '').lower()
        processed += 1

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

        # 每 10000 行打印一次进度
        if processed % 50000 == 0:
            elapsed = time.time() - start_time
            speed = processed / elapsed
            print(f'  已解析 {processed:,} 行, 匹配 {matched}, 找到 {len(results)} 词, '
                  f'速率 {speed:.0f} 行/秒')

        # 如果所有词都找到了，提前结束
        if len(results) >= len(all_needed):
            print('所有需要的词都已找到，提前结束')
            break

    elapsed = time.time() - start_time
    print(f'\n解析完成: {processed:,} 行, 匹配 {matched}, 找到 {len(results)} 词')
    print(f'耗时: {elapsed:.1f} 秒')

    # 统计
    has_uk = sum(1 for v in results.values() if 'uk' in v)
    has_us = sum(1 for v in results.values() if 'us' in v)
    has_both = sum(1 for v in results.values() if 'uk' in v and 'us' in v)
    print(f'有英音: {has_uk}, 有美音: {has_us}, 双音标: {has_both}')

    # 写入数据库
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
