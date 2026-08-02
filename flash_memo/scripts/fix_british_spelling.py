import sqlite3
import re

DB_PATH = 'assets/dictionary.db'

# 英式 -> 美式拼写规则（常见且安全的）
BRITISH_TO_AMERICAN = [
    (r'ise$', 'ize'),    # organise -> organize
    (r'yse$', 'yze'),    # analyse -> analyze
    (r'our$', 'or'),     # colour -> color
    (r'ogue$', 'og'),    # catalogue -> catalog
    (r're$', 'er'),      # centre -> center
]


def to_american(word):
    """尝试将英式拼写转为美式拼写"""
    for pattern, replacement in BRITISH_TO_AMERICAN:
        if re.search(pattern, word):
            american = re.sub(pattern, replacement, word)
            return american
    return None


def main():
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()

    # 获取缺音标的词
    cursor.execute("SELECT word FROM dict WHERE phonetic IS NULL OR phonetic = ''")
    need_uk = [row[0] for row in cursor.fetchall()]

    cursor.execute("SELECT word FROM dict WHERE phonetic_us IS NULL OR phonetic_us = ''")
    need_us = [row[0] for row in cursor.fetchall()]

    # 建立已有音标的词库
    cursor.execute("SELECT word, phonetic, phonetic_us FROM dict WHERE phonetic IS NOT NULL AND phonetic != ''")
    all_phonetics = {row[0].lower(): {'uk': row[1], 'us': row[2]} for row in cursor.fetchall()}

    fixed_uk = 0
    fixed_us = 0

    # 补英音
    for word in need_uk:
        american = to_american(word.lower())
        if american and american in all_phonetics:
            phonetic = all_phonetics[american]['uk']
            if phonetic:
                cursor.execute("UPDATE dict SET phonetic = ? WHERE word = ?", (phonetic, word))
                fixed_uk += cursor.rowcount

    # 补美音（英式拼写变体的美音通常和美式拼写一样）
    for word in need_us:
        american = to_american(word.lower())
        if american and american in all_phonetics:
            phonetic_us = all_phonetics[american]['us']
            # 如果没有美音，用英音代替
            if not phonetic_us:
                phonetic_us = all_phonetics[american]['uk']
            if phonetic_us:
                cursor.execute("UPDATE dict SET phonetic_us = ? WHERE word = ?", (phonetic_us, word))
                fixed_us += cursor.rowcount

    conn.commit()

    # 再试一次：对缺美音的词，如果英音有，直接复制英音作为美音
    cursor.execute("SELECT word, phonetic FROM dict WHERE (phonetic_us IS NULL OR phonetic_us = '') AND phonetic IS NOT NULL AND phonetic != ''")
    fallback_us = 0
    for word, phonetic in cursor.fetchall():
        cursor.execute("UPDATE dict SET phonetic_us = ? WHERE word = ?", (phonetic, word))
        fallback_us += cursor.rowcount

    conn.commit()
    conn.close()

    print(f'英式拼写转换补英音: {fixed_uk}')
    print(f'英式拼写转换补美音: {fixed_us}')
    print(f'英音fallback补美音: {fallback_us}')


if __name__ == '__main__':
    main()
