import sqlite3
import requests
import time
import os
import json
from concurrent.futures import ThreadPoolExecutor, as_completed
from queue import Queue
import threading

DB_PATH = 'assets/dictionary.db'
CHECKPOINT = 'temp/dict_phonetic_dual_progress.json'
MAX_WORKERS = 10
DELAY_PER_THREAD = 0.4
HEADERS = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'}

# 模式: 'both' = 只抓两个都缺的, 'us_only' = 只抓缺美音的, 'all' = 全部
MODE = 'both'


def fetch_youdao_phonetic(word):
    """从有道获取英音+美音"""
    url = f"https://dict.youdao.com/jsonapi?q={word}"
    try:
        resp = requests.get(url, headers=HEADERS, timeout=10)
        data = resp.json()
        uk = ""
        us = ""
        if 'ec' in data and 'word' in data['ec'] and data['ec']['word']:
            wdata = data['ec']['word'][0]
            if 'ukphone' in wdata and wdata['ukphone']:
                uk = wdata['ukphone']
            if 'usphone' in wdata and wdata['usphone']:
                us = wdata['usphone']
            # 如果 ukphone 没有但 phone 有，phone 通常是英音
            if not uk and 'phone' in wdata and wdata['phone']:
                uk = wdata['phone']
        return word, uk if uk else None, us if us else None
    except Exception:
        return word, None, None


def get_pending_words():
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()

    if MODE == 'both':
        # 两个都缺
        cursor.execute('''
            SELECT word FROM dict 
            WHERE (phonetic IS NULL OR phonetic = '') AND (phonetic_us IS NULL OR phonetic_us = '')
            ORDER BY 
                CASE cefr_level 
                    WHEN 'a1' THEN 1 WHEN 'a2' THEN 2 WHEN 'b1' THEN 3
                    WHEN 'b2' THEN 4 WHEN 'c1' THEN 5 ELSE 6
                END,
                frequency DESC
        ''')
    elif MODE == 'us_only':
        # 只有英音，缺美音
        cursor.execute('''
            SELECT word FROM dict 
            WHERE phonetic IS NOT NULL AND phonetic != '' AND (phonetic_us IS NULL OR phonetic_us = '')
            ORDER BY 
                CASE cefr_level 
                    WHEN 'a1' THEN 1 WHEN 'a2' THEN 2 WHEN 'b1' THEN 3
                    WHEN 'b2' THEN 4 WHEN 'c1' THEN 5 ELSE 6
                END,
                frequency DESC
        ''')
    else:
        # 全部缺美音的
        cursor.execute('''
            SELECT word FROM dict 
            WHERE phonetic_us IS NULL OR phonetic_us = ''
            ORDER BY 
                CASE cefr_level 
                    WHEN 'a1' THEN 1 WHEN 'a2' THEN 2 WHEN 'b1' THEN 3
                    WHEN 'b2' THEN 4 WHEN 'c1' THEN 5 ELSE 6
                END,
                frequency DESC
        ''')

    words = [row[0] for row in cursor.fetchall()]
    conn.close()
    return words


def db_writer(queue, progress):
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    batch = []
    last_save = time.time()

    while True:
        item = queue.get()
        if item is None:
            break
        word, uk, us = item

        if uk and us:
            batch.append((uk, us, word))
            progress[word] = {'status': 'both'}
        elif uk:
            batch.append((uk, None, word))
            progress[word] = {'status': 'uk_only'}
        elif us:
            batch.append((None, us, word))
            progress[word] = {'status': 'us_only'}
        else:
            progress[word] = {'status': 'empty'}
            continue

        if len(batch) >= 50:
            for b in batch:
                if b[0] and b[1]:
                    cursor.execute('UPDATE dict SET phonetic = ?, phonetic_us = ? WHERE word = ?', b)
                elif b[0]:
                    cursor.execute('UPDATE dict SET phonetic = ? WHERE word = ?', (b[0], b[2]))
                elif b[1]:
                    cursor.execute('UPDATE dict SET phonetic_us = ? WHERE word = ?', (b[1], b[2]))
            conn.commit()
            batch = []

        if time.time() - last_save > 30:
            for b in batch:
                if b[0] and b[1]:
                    cursor.execute('UPDATE dict SET phonetic = ?, phonetic_us = ? WHERE word = ?', b)
                elif b[0]:
                    cursor.execute('UPDATE dict SET phonetic = ? WHERE word = ?', (b[0], b[2]))
                elif b[1]:
                    cursor.execute('UPDATE dict SET phonetic_us = ? WHERE word = ?', (b[1], b[2]))
            conn.commit()
            batch = []
            with open(CHECKPOINT, 'w', encoding='utf-8') as f:
                json.dump(progress, f, ensure_ascii=False)
            last_save = time.time()

    # 收尾
    for b in batch:
        if b[0] and b[1]:
            cursor.execute('UPDATE dict SET phonetic = ?, phonetic_us = ? WHERE word = ?', b)
        elif b[0]:
            cursor.execute('UPDATE dict SET phonetic = ? WHERE word = ?', (b[0], b[2]))
        elif b[1]:
            cursor.execute('UPDATE dict SET phonetic_us = ? WHERE word = ?', (b[1], b[2]))
    conn.commit()
    with open(CHECKPOINT, 'w', encoding='utf-8') as f:
        json.dump(progress, f, ensure_ascii=False)
    conn.close()


def main():
    progress = {}
    if os.path.exists(CHECKPOINT):
        with open(CHECKPOINT, 'r', encoding='utf-8') as f:
            progress = json.load(f)
        print(f"从断点恢复: {len(progress)} 个词已处理")

    all_pending = get_pending_words()
    pending = [w for w in all_pending if w not in progress]
    print(f"模式: {MODE}, 总待处理: {len(all_pending)}, 实际待处理: {len(pending)}")

    if not pending:
        print("所有词已处理完毕!")
        return

    result_queue = Queue()
    writer_thread = threading.Thread(target=db_writer, args=(result_queue, progress))
    writer_thread.start()

    both_ok = 0
    uk_only = 0
    us_only = 0
    empty = 0
    processed = 0
    total_pending = len(pending)
    start_time = time.time()
    print_lock = threading.Lock()

    def process_word(word):
        nonlocal both_ok, uk_only, us_only, empty, processed
        time.sleep(DELAY_PER_THREAD)
        word, uk, us = fetch_youdao_phonetic(word)
        result_queue.put((word, uk, us))

        with print_lock:
            processed += 1
            if uk and us:
                both_ok += 1
            elif uk:
                uk_only += 1
            elif us:
                us_only += 1
            else:
                empty += 1

            if processed % 100 == 0:
                elapsed = time.time() - start_time
                rate = processed / elapsed if elapsed > 0 else 0
                remaining = (total_pending - processed) / rate if rate > 0 else 0
                print(f"  [{processed}/{total_pending}] 英+美: {both_ok}, 仅英: {uk_only}, 仅美: {us_only}, "
                      f"无: {empty}, 速率: {rate:.1f}词/秒, 预计: {remaining/60:.1f}分钟")

    print(f"启动 {MAX_WORKERS} 线程...")

    with ThreadPoolExecutor(max_workers=MAX_WORKERS) as executor:
        futures = [executor.submit(process_word, word) for word in pending]
        for future in as_completed(futures):
            try:
                future.result()
            except Exception as e:
                print(f"线程错误: {e}")

    result_queue.put(None)
    writer_thread.join()

    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute("SELECT COUNT(*) FROM dict WHERE phonetic IS NOT NULL AND phonetic != ''")
    total_uk = cursor.fetchone()[0]
    cursor.execute("SELECT COUNT(*) FROM dict WHERE phonetic_us IS NOT NULL AND phonetic_us != ''")
    total_us = cursor.fetchone()[0]
    conn.close()

    print(f"\n{'='*50}")
    print(f"完成! 本次处理: {processed}")
    print(f"英+美: {both_ok}, 仅英: {uk_only}, 仅美: {us_only}, 无: {empty}")
    print(f"数据库总计 - 英音: {total_uk}, 美音: {total_us}")
    print(f"{'='*50}")


if __name__ == '__main__':
    main()
