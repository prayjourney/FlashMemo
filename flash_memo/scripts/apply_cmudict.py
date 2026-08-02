import sqlite3
import re

DB_PATH = 'assets/dictionary.db'
CMUDICT_PATH = 'temp/cmudict-0.7b'

# ARPAbet -> IPA 映射
ARPABET_TO_IPA = {
    'AA': 'ɑ', 'AA0': 'ɑ', 'AA1': 'ɑ', 'AA2': 'ɑ',
    'AE': 'æ', 'AE0': 'æ', 'AE1': 'æ', 'AE2': 'æ',
    'AH': 'ə', 'AH0': 'ə', 'AH1': 'ʌ', 'AH2': 'ʌ',
    'AO': 'ɔ', 'AO0': 'ɔ', 'AO1': 'ɔ', 'AO2': 'ɔ',
    'AW': 'aʊ', 'AW0': 'aʊ', 'AW1': 'aʊ', 'AW2': 'aʊ',
    'AY': 'aɪ', 'AY0': 'aɪ', 'AY1': 'aɪ', 'AY2': 'aɪ',
    'B': 'b',
    'CH': 'tʃ',
    'D': 'd',
    'DH': 'ð',
    'EH': 'ɛ', 'EH0': 'ɛ', 'EH1': 'ɛ', 'EH2': 'ɛ',
    'ER': 'ɜr', 'ER0': 'ɜr', 'ER1': 'ɜr', 'ER2': 'ɜr',
    'EY': 'eɪ', 'EY0': 'eɪ', 'EY1': 'eɪ', 'EY2': 'eɪ',
    'F': 'f',
    'G': 'g',
    'HH': 'h',
    'IH': 'ɪ', 'IH0': 'ɪ', 'IH1': 'ɪ', 'IH2': 'ɪ',
    'IY': 'i', 'IY0': 'i', 'IY1': 'i', 'IY2': 'i',
    'JH': 'dʒ',
    'K': 'k',
    'L': 'l',
    'M': 'm',
    'N': 'n',
    'NG': 'ŋ',
    'OW': 'oʊ', 'OW0': 'oʊ', 'OW1': 'oʊ', 'OW2': 'oʊ',
    'OY': 'ɔɪ', 'OY0': 'ɔɪ', 'OY1': 'ɔɪ', 'OY2': 'ɔɪ',
    'P': 'p',
    'R': 'r',
    'S': 's',
    'SH': 'ʃ',
    'T': 't',
    'TH': 'θ',
    'UH': 'ʊ', 'UH0': 'ʊ', 'UH1': 'ʊ', 'UH2': 'ʊ',
    'UW': 'u', 'UW0': 'u', 'UW1': 'u', 'UW2': 'u',
    'V': 'v',
    'W': 'w',
    'Y': 'j',
    'Z': 'z',
    'ZH': 'ʒ',
}


def arpabet_to_ipa(phones):
    """将 ARPAbet 音素列表转为 IPA 字符串，并添加重音标记"""
    result = []
    i = 0
    while i < len(phones):
        phone = phones[i]
        # 提取数字
        stress = None
        if phone[-1].isdigit():
            stress = phone[-1]
            base = phone[:-1]
        else:
            base = phone

        # 查找 IPA
        ipa = ARPABET_TO_IPA.get(phone, ARPABET_TO_IPA.get(base, phone))

        # 重音标记：数字1=主重音(ˈ)，数字2=次重音(ˌ)
        if stress == '1':
            result.append('ˈ' + ipa)
        elif stress == '2':
            result.append('ˌ' + ipa)
        else:
            result.append(ipa)
        i += 1

    return ''.join(result)


def load_cmudict():
    """加载 CMUdict，返回 word_lower -> ipa 的映射"""
    phonetic_map = {}
    with open(CMUDICT_PATH, 'r', encoding='latin-1') as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith(';;;'):
                continue
            parts = line.split()
            if len(parts) < 2:
                continue
            word = parts[0]
            # 去掉变体标记，如 ABANDON(1) -> ABANDON
            word = re.sub(r'\(\d+\)$', '', word)
            word_lower = word.lower()
            phones = parts[1:]
            ipa = arpabet_to_ipa(phones)
            # 只取第一个发音
            if word_lower not in phonetic_map:
                phonetic_map[word_lower] = ipa
    return phonetic_map


def main():
    print("Loading CMUdict...")
    cmudict = load_cmudict()
    print(f"Loaded {len(cmudict)} entries from CMUdict")

    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()

    # 获取所有需要补美音的词
    cursor.execute("SELECT word FROM dict WHERE phonetic_us IS NULL OR phonetic_us = ''")
    words_to_update = [row[0] for row in cursor.fetchall()]
    print(f"Words missing US phonetic: {len(words_to_update)}")

    # 匹配并更新
    updated = 0
    not_found = []
    batch = []

    for word in words_to_update:
        word_lower = word.lower()
        if word_lower in cmudict:
            ipa = cmudict[word_lower]
            batch.append((ipa, word))
            updated += 1
        else:
            not_found.append(word)

    if batch:
        cursor.executemany('UPDATE dict SET phonetic_us = ? WHERE word = ?', batch)
        conn.commit()

    # 统计
    cursor.execute("SELECT COUNT(*) FROM dict WHERE phonetic_us IS NOT NULL AND phonetic_us != ''")
    total_us = cursor.fetchone()[0]

    cursor.execute("SELECT COUNT(*) FROM dict WHERE phonetic IS NOT NULL AND phonetic != ''")
    total_uk = cursor.fetchone()[0]

    conn.close()

    print(f"\n{'='*50}")
    print(f"Updated {updated} words with US phonetic from CMUdict")
    print(f"Not found in CMUdict: {len(not_found)}")
    print(f"Database totals - UK phonetic: {total_uk}, US phonetic: {total_us}")
    print(f"{'='*50}")

    # 保存未匹配的词
    if not_found:
        with open('temp/cmudict_not_found.txt', 'w', encoding='utf-8') as f:
            for w in not_found:
                f.write(w + '\n')
        print(f"Saved {len(not_found)} unmatched words to temp/cmudict_not_found.txt")


if __name__ == '__main__':
    main()
