import tarfile
import sqlite3
import re

TATOEBA_TAR = r'C:\Users\zgy-io\Desktop\2\sentences.tar.bz2'
DB_PATH = 'assets/dictionary.db'


def build_index(word_set):
    print('Parsing Tatoeba sentences from tar.bz2...')
    index = {}
    total = 0
    eng_count = 0

    with tarfile.open(TATOEBA_TAR, 'r:bz2') as tar:
        member = tar.getmember('sentences.csv')
        f = tar.extractfile(member)
        for line in f:
            total += 1
            parts = line.decode('utf-8').strip().split('\t')
            if len(parts) < 3:
                continue
            sid, lang, text = parts[0], parts[1], parts[2]
            if lang != 'eng':
                continue
            eng_count += 1

            words_in_sentence = set(re.findall(r"[a-zA-Z']+", text.lower()))
            for w in words_in_sentence:
                if w in word_set:
                    if w not in index:
                        index[w] = []
                    index[w].append(text)

            if total % 500000 == 0:
                print(f'  processed {total:,} lines, {eng_count:,} eng, indexed {len(index)} words')

    print(f'Done: {total:,} total lines, {eng_count:,} english, {len(index)} words matched')
    return index


def select_best(sentences, word):
    best = None
    best_score = float('inf')
    word_lower = word.lower()
    pattern = re.compile(r'\b' + re.escape(word_lower) + r'\b')

    for text in sentences:
        if not pattern.search(text.lower()):
            continue
        score = len(text)
        if score < best_score:
            best_score = score
            best = text

    return best


def main():
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()

    # 读取原始大小写的词，建立 lower -> original 映射
    cursor.execute('SELECT word FROM dict')
    word_map = {}
    for row in cursor.fetchall():
        w = row[0]
        word_map[w.lower()] = w

    word_set = set(word_map.keys())
    print(f'Word bank: {len(word_set)} words')

    index = build_index(word_set)

    print('\nSelecting best sentences...')
    updates = []
    matched = 0
    for word_lower in word_set:
        if word_lower not in index:
            continue
        best = select_best(index[word_lower], word_lower)
        if best:
            updates.append((best, word_map[word_lower]))
            matched += 1

    print(f'Matched {matched} words with sentences')

    print('\nUpdating database (this may take a minute)...')
    cursor.execute("UPDATE dict SET example = ''")

    # 分批次更新，每批 1000 条
    batch_size = 1000
    for i in range(0, len(updates), batch_size):
        batch = updates[i:i + batch_size]
        cursor.executemany("UPDATE dict SET example = ? WHERE word = ?", batch)
        conn.commit()
        if (i // batch_size + 1) % 10 == 0:
            print(f'  updated {min(i + batch_size, len(updates))} / {len(updates)}')

    conn.commit()

    cursor.execute("SELECT COUNT(*) FROM dict WHERE example IS NOT NULL AND example != ''")
    count = cursor.fetchone()[0]
    print(f'Final example count: {count} / {len(word_set)}')

    conn.close()


if __name__ == '__main__':
    main()
