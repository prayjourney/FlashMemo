import tarfile
import sqlite3
import re
import requests
import os
import io

DB_PATH = 'assets/dictionary.db'
TATOEBA_URL = 'https://downloads.tatoeba.org/exports/sentences.tar.bz2'
TATOEBA_TAR = 'temp/sentences.tar.bz2'


def download():
    if os.path.exists(TATOEBA_TAR):
        size = os.path.getsize(TATOEBA_TAR) / 1024 / 1024
        print(f'File exists: {TATOEBA_TAR} ({size:.1f} MB)')
        return
    print('Downloading Tatoeba sentences.tar.bz2 (~217MB)...')
    resp = requests.get(TATOEBA_URL, stream=True, timeout=120)
    with open(TATOEBA_TAR, 'wb') as f:
        downloaded = 0
        for chunk in resp.iter_content(chunk_size=8192):
            f.write(chunk)
            downloaded += len(chunk)
            if downloaded % (10 * 1024 * 1024) == 0:
                print(f'  downloaded {downloaded / 1024 / 1024:.0f} MB')
    print(f'Downloaded: {os.path.getsize(TATOEBA_TAR) / 1024 / 1024:.1f} MB')


def build_index(word_set):
    """从 tar.bz2 中读取 sentences.csv，建立 word -> [sentences] 索引"""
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
                    index[w].append((sid, text))

            if total % 500000 == 0:
                print(f'  processed {total:,} lines, {eng_count:,} eng, indexed {len(index)} words')

    print(f'Done: {total:,} total lines, {eng_count:,} english, {len(index)} words matched')
    return index


def select_best(sentences, word):
    best = None
    best_score = float('inf')
    word_lower = word.lower()
    pattern = re.compile(r'\b' + re.escape(word_lower) + r'\b')

    for sid, text in sentences:
        if not pattern.search(text.lower()):
            continue
        score = len(text)
        if score < best_score:
            best_score = score
            best = text

    return best


def main():
    download()

    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute('SELECT word FROM dict')
    word_set = {row[0].lower() for row in cursor.fetchall()}
    print(f'Word bank: {len(word_set)} words')

    index = build_index(word_set)

    print('\nSelecting best sentences...')
    updates = []
    matched = 0
    for word in word_set:
        if word not in index:
            continue
        best = select_best(index[word], word)
        if best:
            updates.append((best, word))
            matched += 1

    print(f'Matched {matched} words with sentences')

    print('\nUpdating database...')
    cursor.execute("UPDATE dict SET example = ''")
    cursor.executemany("UPDATE dict SET example = ? WHERE LOWER(word) = ?", updates)
    conn.commit()

    cursor.execute("SELECT COUNT(*) FROM dict WHERE example IS NOT NULL AND example != ''")
    count = cursor.fetchone()[0]
    print(f'Final example count: {count} / {len(word_set)}')

    conn.close()


if __name__ == '__main__':
    main()
