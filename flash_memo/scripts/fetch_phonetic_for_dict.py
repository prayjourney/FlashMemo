import sqlite3
import requests
import time
import os
import json
from concurrent.futures import ThreadPoolExecutor, as_completed
from queue import Queue
import threading

DB_PATH = 'assets/dictionary.db'
CHECKPOINT = 'temp/dict_phonetic_progress.json'
MAX_WORKERS = 10
DELAY_PER_THREAD = 0.35
HEADERS = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'}


def fetch_youdao_phonetic(word):
    """从有道词典获取音标（优先英音，其次美音）"""
    url = f"https://dict.youdao.com/jsonapi?q={word}"
    try:
        resp = requests.get(url, headers=HEADERS, timeout=10)
        data = resp.json()
        phonetic = ""
        if 'ec' in data and 'word' in data['ec'] and data['ec']['word']:
            wdata = data['ec']['word'][0]
            if 'phone' in wdata and wdata['phone']:
                phonetic = wdata['phone']
            elif 'ukphone' in wdata and wdata['ukphone']:
                phonetic = wdata['ukphone']
            elif 'usphone' in wdata and wdata['usphone']:
                phonetic = wdata['usphone']
        return word, phonetic if phonetic else None
    except Exception:
        return word, None


def get_pending_words():
    """从数据库获取缺音标的词，按优先级排序"""
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute('''
        SELECT word FROM dict 
        WHERE phonetic IS NULL OR phonetic = ''
        ORDER BY 
            CASE cefr_level 
                WHEN 'a1' THEN 1
                WHEN 'a2' THEN 2
                WHEN 'b1' THEN 3
                WHEN 'b2' THEN 4
                WHEN 'c1' THEN 5
                ELSE 6
            END,
            frequency DESC
    ''')
    words = [row[0] for row in cursor.fetchall()]
    conn.close()
    return words


def db_writer(queue, progress):
    """后台线程：从队列取结果写入数据库"""
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    batch = []
    last_save = time.time()

    while True:
        item = queue.get()
        if item is None:
            break
        word, phonetic = item
        batch.append((phonetic, word))
        progress[word] = {'status': 'ok' if phonetic else 'empty'}

        if len(batch) >= 50:
            cursor.executemany('UPDATE dict SET phonetic = ? WHERE word = ?', batch)
            conn.commit()
            batch = []

        if time.time() - last_save > 30:
            if batch:
                cursor.executemany('UPDATE dict SET phonetic = ? WHERE word = ?', batch)
                conn.commit()
                batch = []
            with open(CHECKPOINT, 'w', encoding='utf-8') as f:
                json.dump(progress, f, ensure_ascii=False)
            last_save = time.time()

    if batch:
        cursor.executemany('UPDATE dict SET phonetic = ? WHERE word = ?', batch)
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
    print(f"总缺音标词: {len(all_pending)}, 待处理: {len(pending)}")

    if not pending:
        print("所有词已处理完毕!")
        return

    result_queue = Queue()
    writer_thread = threading.Thread(target=db_writer, args=(result_queue, progress))
    writer_thread.start()

    updated = 0
    empty = 0
    processed = 0
    total_pending = len(pending)
    start_time = time.time()
    print_lock = threading.Lock()

    def process_word(word):
        nonlocal updated, empty, processed
        time.sleep(DELAY_PER_THREAD)
        word, phonetic = fetch_youdao_phonetic(word)
        result_queue.put((word, phonetic))

        with print_lock:
            processed += 1
            if phonetic:
                updated += 1
            else:
                empty += 1
            if processed % 100 == 0:
                elapsed = time.time() - start_time
                rate = processed / elapsed if elapsed > 0 else 0
                remaining = (total_pending - processed) / rate if rate > 0 else 0
                print(f"  [{processed}/{total_pending}] 成功: {updated}, 无音标: {empty}, "
                      f"速率: {rate:.1f}词/秒, 预计剩余: {remaining/60:.1f}分钟")

    print(f"启动 {MAX_WORKERS} 线程, 每线程间隔 {DELAY_PER_THREAD}秒...")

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
    total_with_phonetic = cursor.fetchone()[0]
    conn.close()

    print(f"\n{'='*50}")
    print(f"完成! 本次处理: {processed}")
    print(f"成功获取音标: {updated}")
    print(f"无音标: {empty}")
    print(f"数据库中共有音标: {total_with_phonetic}")
    print(f"{'='*50}")


if __name__ == '__main__':
    main()
